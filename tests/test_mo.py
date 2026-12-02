import json, os, subprocess, sys, tarfile, tempfile, unittest, io
from pathlib import Path
MO = str(Path(__file__).parent.parent / "mo" / "mo.py")

def mo(root, *args, check=True):
    r = subprocess.run([sys.executable, MO, "--root", str(root), "-y", *args],
                       capture_output=True, text=True)
    if check and r.returncode:
        raise AssertionError(r.stderr + r.stdout)
    return r

class T(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.repo, self.root = self.tmp / "repo", self.tmp / "root"
        self.repo.mkdir(); self.root.mkdir()

    def mk(self, name, ver, files, deps=(), config=()):
        d = self.tmp / f"src-{name}-{ver}"
        for rel, content in files.items():
            p = d / rel; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(content)
        args = ["pack", str(d), "--name", name, "--version", ver, "-o", str(self.repo / f"{name}-{ver}.mo")]
        for x in deps: args += ["--dep", x]
        for x in config: args += ["--config", x]
        mo(self.root, *args)

    def setup_repo(self):
        mo(self.root, "repo-index", str(self.repo))
        (self.root / "etc/mo").mkdir(parents=True, exist_ok=True)
        (self.root / "etc/mo/mo.toml").write_text(f'[[repos]]\nname="t"\nurl="{self.repo}"\n')
        mo(self.root, "update")

    def test_full_cycle(self):
        self.mk("libpcap", "1.10.5", {"usr/lib/libpcap.so": "lib"})
        self.mk("nmap", "7.95", {"usr/bin/nmap": "bin", "etc/nmap.conf": "v1"}, ["libpcap"], ["etc/nmap.conf"])
        self.setup_repo()
        mo(self.root, "install", "nmap")
        self.assertTrue((self.root / "usr/bin/nmap").exists())
        self.assertTrue((self.root / "usr/lib/libpcap.so").exists())     # dependency pulled in
        self.assertIn("nmap", mo(self.root, "list").stdout)
        self.assertIn("libpcap", mo(self.root, "owns", "/usr/lib/libpcap.so").stdout)
        # refuses to remove a needed dependency
        self.assertNotEqual(mo(self.root, "remove", "libpcap", check=False).returncode, 0)
        # upgrade preserves a user-edited config, drops files that disappeared
        (self.root / "etc/nmap.conf").write_text("user-edit")
        self.mk("nmap", "7.96", {"usr/bin/nmap": "bin2", "etc/nmap.conf": "v2"}, ["libpcap"], ["etc/nmap.conf"])
        self.setup_repo()
        mo(self.root, "upgrade")
        self.assertEqual((self.root / "usr/bin/nmap").read_text(), "bin2")
        self.assertEqual((self.root / "etc/nmap.conf").read_text(), "user-edit")
        self.assertEqual((self.root / "etc/nmap.conf.monew").read_text(), "v2")
        # remove with autoremove cleans orphaned deps and empty dirs
        mo(self.root, "remove", "nmap", "--autoremove")
        self.assertFalse((self.root / "usr/bin").exists())
        self.assertEqual(mo(self.root, "list").stdout.strip(), "")

    def test_checksum_tamper(self):
        self.mk("a", "1", {"usr/bin/a": "x"})
        self.setup_repo()
        (self.repo / "a-1.mo").write_bytes(b"corrupt")
        r = mo(self.root, "install", "a", check=False)
        self.assertNotEqual(r.returncode, 0); self.assertIn("checksum", r.stderr)

    def test_missing_and_cycle(self):
        self.mk("x", "1", {"f": "1"}, ["y"]); self.mk("y", "1", {"g": "1"}, ["x"])
        self.setup_repo()
        self.assertIn("cycle", mo(self.root, "install", "x", check=False).stderr)
        self.assertIn("not found", mo(self.root, "install", "nope", check=False).stderr)

    def test_path_traversal_rejected(self):
        evil = self.tmp / "evil.mo"
        with tarfile.open(evil, "w:xz") as t:
            meta = json.dumps({"name": "evil", "version": "1"}).encode()
            ti = tarfile.TarInfo(".MOINFO"); ti.size = len(meta); t.addfile(ti, io.BytesIO(meta))
            ti = tarfile.TarInfo("../escape"); ti.size = 1; t.addfile(ti, io.BytesIO(b"x"))
        (self.root / "etc/mo").mkdir(parents=True)
        r = mo(self.root, "install", str(evil), check=False)
        self.assertNotEqual(r.returncode, 0)
        self.assertFalse((self.tmp / "root/../escape").exists())

    def test_file_conflict(self):
        self.mk("a", "1", {"usr/bin/tool": "a"}); self.mk("b", "1", {"usr/bin/tool": "b"})
        self.setup_repo()
        mo(self.root, "install", "a")
        self.assertIn("already owned", mo(self.root, "install", "b", check=False).stderr)

if __name__ == "__main__":
    unittest.main()
