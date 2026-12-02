"""Checks that catch the mistakes bash -n cannot: heredocs that leak, stray lines, bad file modes."""
import re, subprocess, unittest
from pathlib import Path
ROOT = Path(__file__).parent.parent
SCRIPTS = sorted(list((ROOT / "build").glob("*.sh")) + list((ROOT / "build/recipes").glob("*.sh")) + list((ROOT / "tests").glob("*.sh")))

def heredocs(text):
    """yield (tag, start_line, end_line or None) for every <<TAG / <<'TAG' heredoc"""
    lines = text.split("\n"); out = []; i = 0
    while i < len(lines):
        m = re.search(r"<<-?\s*['\"]?([A-Za-z_][A-Za-z_0-9]*)['\"]?", lines[i])
        if m and not lines[i].lstrip().startswith("#"):
            tag = m.group(1); j = i + 1
            while j < len(lines) and lines[j].strip() != tag: j += 1
            out.append((tag, i + 1, j + 1 if j < len(lines) else None)); i = j
        i += 1
    return out

class Scripts(unittest.TestCase):
    def test_syntax(self):
        for s in SCRIPTS:
            r = subprocess.run(["bash", "-n", str(s)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"{s}: {r.stderr}")
    def test_heredocs_closed(self):
        for s in SCRIPTS:
            for tag, a, b in heredocs(s.read_text()):
                self.assertIsNotNone(b, f"{s}: heredoc <<{tag} opened on line {a} is never closed")
    def test_grub_menu_only_inside_heredoc(self):
        text = (ROOT / "build/image.sh").read_text(); lines = text.split("\n")
        spans = [(a, b) for tag, a, b in heredocs(text) if tag == "GRUB"]
        self.assertEqual(len(spans), 1, "exactly one GRUB heredoc expected")
        a, b = spans[0]
        for n, l in enumerate(lines, 1):
            if l.startswith("menuentry") or l.startswith("set timeout"):
                self.assertTrue(a < n < b, f"image.sh line {n} ('{l[:40]}...') is outside the GRUB heredoc: the shell would run it")
    def test_grub_cfg_content(self):
        text = (ROOT / "build/image.sh").read_text(); lines = text.split("\n")
        (_, a, b), = [h for h in heredocs(text) if h[0] == "GRUB"]
        body = "\n".join(lines[a:b - 1])
        self.assertEqual(len(re.findall(r'^menuentry ', body, re.M)), 4)
        for e in re.findall(r'^menuentry .*', body, re.M):
            self.assertIn("console=ttyS0,115200 console=tty0", e, "screen (tty0) must be the LAST console")
            self.assertTrue(e.rstrip().endswith("}"))
        self.assertIn("kk.debug=1", body)
    def test_overlay_scripts_executable_syntax(self):
        for s in list((ROOT / "overlay").rglob("kk-*")) + list((ROOT / "overlay-desktop/usr/bin").glob("*")) + [ROOT / "build/initramfs-init"]:
            r = subprocess.run(["sh", "-n", str(s)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"{s}: {r.stderr}")

class Sysroot(unittest.TestCase):
    """mkpkg must keep the shared sysroot usable for the NEXT package (the bugs that cost us build hours)."""
    def run_mkpkg(self, files):
        import os, tempfile
        work = Path(tempfile.mkdtemp()); (work / "toolchain/bin").mkdir(parents=True)
        gcc = work / "toolchain/bin/x86_64-linux-musl-gcc"; gcc.write_text("#!/bin/sh\n"); gcc.chmod(0o755)
        dest = work / "dest"
        for rel, data in files.items():
            p = dest / rel; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(data)
        script = f'. "{ROOT}/build/lib.sh"; export DESTDIR="{dest}" name=t version=1 deps="" desc=t; mkpkg'
        r = subprocess.run(["bash", "-c", script], capture_output=True, text=True, env={**os.environ, "WORK": str(work)})
        self.assertEqual(r.returncode, 0, r.stderr)
        return work
    def test_no_la_files_in_sysroot(self):
        w = self.run_mkpkg({"usr/lib/libXau.la": "la", "usr/lib/libXau.so.6": "so", "usr/lib/libfoo.a": "a"})
        self.assertFalse(list((w / "sysroot").rglob("*.la")), "libtool .la files must not enter the sysroot")
        self.assertTrue((w / "sysroot/usr/lib/libXau.so.6").exists(), "the library itself must be kept")
    def test_no_musl_libc_in_sysroot_but_in_package(self):
        w = self.run_mkpkg({"usr/lib/libc.so": "libc", "usr/lib/libz.so": "z"})
        self.assertFalse((w / "sysroot/usr/lib/libc.so").exists(), "musl libc.so would hijack build-machine links")
        self.assertTrue((w / "sysroot/usr/lib/libz.so").exists())
        import tarfile
        names = tarfile.open(next((w / "repo").glob("t-1-*.mo"))).getnames()
        self.assertIn("usr/lib/libc.so", names, "the package for the final system must still ship libc.so")

class Verify(unittest.TestCase):
    """verify.sh must name the files that drifted: this is what stops 'old recipe, new scripts' mixes."""
    def setUp(self):
        import shutil, tempfile
        self.d = Path(tempfile.mkdtemp()) / "kk"
        shutil.copytree(ROOT, self.d, ignore=shutil.ignore_patterns("work", "__pycache__", "MANIFEST.sha256"))
        subprocess.run(["bash", str(self.d / "build/make-manifest.sh"), str(self.d)], check=True, capture_output=True)
    def verify(self): return subprocess.run(["bash", str(self.d / "build/verify.sh")], capture_output=True, text=True)
    def test_clean_copy_passes(self):
        r = self.verify(); self.assertEqual(r.returncode, 0, r.stdout); self.assertIn("verify: OK", r.stdout)
    def test_modified_file_is_named(self):
        (self.d / "build/recipes/nmap.sh").write_text("old recipe\n")
        r = self.verify(); self.assertNotEqual(r.returncode, 0)
        self.assertIn("build/recipes/nmap.sh", r.stdout); self.assertIn("differs", r.stdout)
    def test_missing_and_leftover_files(self):
        (self.d / "build/lib.sh").unlink(); (self.d / "build/recipes/wireshark.sh").write_text("x")
        r = self.verify(); self.assertNotEqual(r.returncode, 0)
        self.assertIn("build/lib.sh", r.stdout); self.assertIn("(missing)", r.stdout)
        self.assertIn("build/recipes/wireshark.sh", r.stdout); self.assertIn("left over", r.stdout)
    def test_skip_verify_and_old_copy(self):
        (self.d / "build/recipes/nmap.sh").write_text("edited\n")
        r = subprocess.run(["bash", str(self.d / "build/verify.sh")], capture_output=True, text=True, env={**__import__("os").environ, "SKIP_VERIFY": "1"})
        self.assertEqual(r.returncode, 0)
        (self.d / "MANIFEST.sha256").unlink(); r = self.verify()
        self.assertNotEqual(r.returncode, 0); self.assertIn("OLD copy", r.stdout)

class SysrootClean(unittest.TestCase):
    def test_sysroot_clean_heals_an_old_work_folder(self):
        import os, tempfile
        work = Path(tempfile.mkdtemp()); (work / "toolchain/bin").mkdir(parents=True)
        g = work / "toolchain/bin/x86_64-linux-musl-gcc"; g.write_text("#!/bin/sh\n"); g.chmod(0o755)
        lib = work / "sysroot/usr/lib"; lib.mkdir(parents=True)
        for n in ("libxcb.la", "libXau.la", "libc.so", "ld-musl-x86_64.so.1", "libXau.so.6"): (lib / n).write_text("x")
        r = subprocess.run(["bash", "-c", f'. "{ROOT}/build/lib.sh"; sysroot_clean'], capture_output=True, text=True,
                           env={**os.environ, "WORK": str(work)})
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(sorted(p.name for p in lib.iterdir()), ["libXau.so.6"], "only real libraries may remain")
    def test_mobuild_cleans_before_each_build(self):
        self.assertIn("sysroot_clean", (ROOT / "build/mobuild.sh").read_text())

class FirstError(unittest.TestCase):
    """mobuild's first_error must find the REAL error for every tool style we have met."""
    def first(self, log):
        import tempfile
        src = (ROOT / "build/mobuild.sh").read_text()
        fn = src[src.index("first_error() {"):src.index("\n}\n", src.index("first_error() {")) + 3]
        f = Path(tempfile.mkdtemp()) / "x.log"; f.write_text(log)
        return subprocess.run(["bash", "-c", f'{fn}\nfirst_error "{f}"'], capture_output=True, text=True).stdout
    def tail(self): return "make[3]: Leaving directory '/x'\nmake[2]: *** [Makefile:827: all] Error 2\nmake[1]: Leaving directory '/y'\n"
    def test_cases(self):
        cases = {
            "libtool": "libtool:   error: '/usr/lib/libXau.la' is not a valid libtool archive\n",
            "gcc": "a.c:3:1: error: boom\n",
            "fatal": "a.c:5:10: fatal error: xcb/xcb.h: No such file or directory\n",
            "ld": "/usr/bin/ld: cannot find -lXfoo: No such file or directory\n",
            "undef": "x.o: undefined reference to `y'\n",
            "configure": "configure: error: libuuid not found\n",
            "meson": "meson.build:316:2: ERROR: Problem encountered\n",
        }
        for name, line in cases.items():
            out = self.first("CC a.o\nCC b.o\n" + line + self.tail() * 3)
            self.assertIn(line.strip()[:25], out, f"{name}: real error not found; got: {out[:80]!r}")
            self.assertNotIn("Leaving directory '/y'", out.split(line.strip()[:25])[0], f"{name}: showed the tail instead")

if __name__ == "__main__":
    unittest.main()
