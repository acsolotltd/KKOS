#!/usr/bin/env python3
"""mo - the KingKong package manager.

    mo update                 refresh package indexes
    mo install <pkg> [...]    install packages (+ dependencies)
    mo remove  <pkg> [...]    remove packages
    mo upgrade                upgrade everything that has a newer version
    mo search <text>          search the indexes
    mo list                   list installed packages
    mo info <pkg>             show package details
    mo files <pkg>            list files owned by a package
    mo owns <path>            which package owns this file?
  repo tooling:
    mo pack DIR --name N --version V [--dep D ...] -o OUT.mo
    mo repo-index DIR         generate DIR/index.json from DIR/*.mo

Standard library only, so it runs on a bare system as soon as Python exists.
Package file (.mo) = tar.xz with a `.MOINFO` JSON member + the file tree.
"""
import argparse, fcntl, hashlib, io, json, os, shutil, subprocess, sys, tarfile
import urllib.request, urllib.parse
from pathlib import Path

try:
    import tomllib
except ImportError:  # pragma: no cover
    tomllib = None

VERSION = "0.1.0"
INFO = ".MOINFO"


class MoError(Exception):
    pass


class Env:
    def __init__(self, root):
        self.root = Path(root)
        self.etc = self.root / "etc/mo"
        self.db = self.root / "var/lib/mo"
        self.installed = self.db / "installed"
        self.indexes = self.db / "indexes"
        self.cache = self.root / "var/cache/mo"

    def ensure(self):
        for d in (self.etc, self.installed, self.indexes, self.cache):
            d.mkdir(parents=True, exist_ok=True)

    def repos(self):
        conf = self.etc / "mo.toml"
        if conf.exists() and tomllib:
            return tomllib.loads(conf.read_text()).get("repos", [])
        return []


class Lock:
    def __init__(self, env):
        self.path = env.db / "lock"

    def __enter__(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        self.f = open(self.path, "w")
        try:
            fcntl.flock(self.f, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            raise MoError("another mo process is running")

    def __exit__(self, *a):
        self.f.close()


def vkey(v):
    """Sortable key: '1.2.10-3' -> ([1,2,10], [3])."""
    ver, _, rel = v.partition("-")

    def parts(s):
        return [(1, int(p), "") if p.isdigit() else (0, 0, p)
                for p in s.replace("_", ".").split(".")]
    return (parts(ver), parts(rel or "0"))


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def safe_name(name):
    p = Path(name)
    if p.is_absolute() or ".." in p.parts:
        raise MoError(f"unsafe path in package: {name}")
    return p


def say(msg):
    print(msg, flush=True)


def load_installed(env):
    out = {}
    if env.installed.exists():
        for f in env.installed.glob("*.json"):
            d = json.loads(f.read_text())
            out[d["name"]] = d
    return out


def save_installed(env, rec):
    (env.installed / f"{rec['name']}.json").write_text(json.dumps(rec, indent=1))


def load_index(env):
    pkgs = {}
    for f in sorted(env.indexes.glob("*.json")):
        d = json.loads(f.read_text())
        for name, p in d["packages"].items():
            p = dict(p, base=d["base"])
            if name not in pkgs or vkey(p["version"]) > vkey(pkgs[name]["version"]):
                pkgs[name] = p
    return pkgs


def fetch(url, dest):
    if "://" not in url:
        url = Path(url).resolve().as_uri()
    req = urllib.request.Request(url, headers={"User-Agent": f"mo/{VERSION}"})
    with urllib.request.urlopen(req, timeout=60) as r, open(dest, "wb") as f:
        shutil.copyfileobj(r, f)


def cmd_update(env, a):
    repos = env.repos()
    if not repos:
        raise MoError(f"no repositories configured in {env.etc / 'mo.toml'}")
    for old in env.indexes.glob("*.json"):
        old.unlink()
    for i, r in enumerate(repos):
        base = r["url"].rstrip("/")
        tmp = env.indexes / f".{i}.tmp"
        say(f"fetch  {r.get('name', base)}")
        fetch(base + "/index.json", tmp)
        d = json.loads(tmp.read_text())
        d["base"] = base
        (env.indexes / f"{i:02d}-{r.get('name', 'repo')}.json").write_text(json.dumps(d))
        tmp.unlink()
    say(f"{len(load_index(env))} packages available")


def resolve(index, installed, wanted):
    """Install order (dependencies first) for packages not yet installed."""
    order, state = [], {}

    def visit(name, chain):
        if name in installed or state.get(name) == 2:
            return
        if state.get(name) == 1:
            raise MoError("dependency cycle: " + " -> ".join(chain + [name]))
        if name not in index:
            raise MoError(f"package not found: {name}"
                          + (f" (needed by {chain[-1]})" if chain else ""))
        state[name] = 1
        for dep in index[name].get("deps", []):
            visit(dep, chain + [name])
        state[name] = 2
        order.append(name)

    for w in wanted:
        visit(w, [])
    return order


def download(env, p):
    dest = env.cache / p["file"]
    if not (dest.exists() and sha256(dest) == p["sha256"]):
        say(f"get    {p['file']}")
        fetch(p["base"] + "/" + urllib.parse.quote(p["file"]), dest)
    if sha256(dest) != p["sha256"]:
        dest.unlink(missing_ok=True)
        raise MoError(f"checksum mismatch for {p['file']}")
    return dest


def install_file(env, path, explicit, installed):
    with tarfile.open(path, "r:*") as tar:
        meta = json.loads(tar.extractfile(INFO).read())
        name = meta["name"]
        members = [m for m in tar.getmembers() if m.name != INFO]
        files = []
        for m in members:
            rel = safe_name(m.name)
            if not (m.isreg() or m.isdir() or m.issym() or m.islnk()):
                raise MoError(f"{name}: refusing special file {m.name}")
            if not m.isdir():
                files.append(str(rel))
        owners = {f: n for n, d in installed.items() if n != name for f in d["files"]}
        for f in files:
            if f in owners:
                raise MoError(f"{name}: {f} already owned by {owners[f]}")
        configs, kept = set(meta.get("config", [])), []
        for m in members:
            rel = str(safe_name(m.name))
            if rel in configs and ((env.root / rel).exists() or (env.root / rel).is_symlink()):
                m.name = rel + ".monew"
                kept.append(rel)
        old = installed.get(name)
        tar.extractall(env.root, members=members, filter="tar")
        if old:  # drop files the new version no longer ships
            for f in set(old["files"]) - set(files):
                (env.root / f).unlink(missing_ok=True)
    rec = {"name": name, "version": meta["version"], "desc": meta.get("desc", ""),
           "deps": meta.get("deps", []), "files": files,
           "explicit": explicit or (old or {}).get("explicit", False)}
    save_installed(env, rec)
    installed[name] = rec
    for k in kept:
        say(f"note   kept existing /{k} (new one saved as /{k}.monew)")
    if meta.get("post_install"):
        say(f"hook   {name}")
        cmd = ["/bin/sh", "-c", meta["post_install"]]
        if str(env.root) != "/":
            cmd = ["chroot", str(env.root)] + cmd
        subprocess.run(cmd, check=False)
    return rec


def cmd_install(env, a):
    index, installed = load_index(env), load_installed(env)
    local = [x for x in a.packages if x.endswith(".mo") and os.path.exists(x)]
    names = [x for x in a.packages if x not in local]
    if names and not index:
        raise MoError("no package index; run `mo update` first")
    for n in [n for n in names if n in installed]:
        say(f"{n} is already installed")
        installed[n]["explicit"] = True
        save_installed(env, installed[n])
    order = resolve(index, installed, names)
    if not order and not local:
        return
    say("will install: " + " ".join([f"{n}-{index[n]['version']}" for n in order] + local))
    total = sum(index[n].get("size", 0) for n in order)
    if total:
        say(f"download size: {total / 1e6:.1f} MB")
    if not a.yes and sys.stdin.isatty():
        if input("proceed? [Y/n] ").strip().lower() not in ("", "y", "yes"):
            return
    # download everything first so a network failure leaves the system untouched
    files = [(n, download(env, index[n])) for n in order] + [(None, Path(x)) for x in local]
    for n, f in files:
        rec = install_file(env, f, n is None or n in names, installed)
        say(f"ok     {rec['name']} {rec['version']}")


def cmd_remove(env, a):
    installed = load_installed(env)
    for n in a.packages:
        if n not in installed:
            raise MoError(f"{n} is not installed")
    gone = set(a.packages)
    if not a.force:
        for n, d in installed.items():
            bad = gone & set(d["deps"]) if n not in gone else set()
            if bad:
                raise MoError(f"cannot remove {', '.join(sorted(bad))}: "
                              f"required by {n} (use --force)")
    for n in a.packages:
        dirs = set()
        for f in installed[n]["files"]:
            p = env.root / f
            if p.is_symlink() or p.exists():
                p.unlink()
            dirs.update(p.parents)
        for dd in sorted(dirs, key=lambda x: -len(x.parts)):
            if dd != env.root and env.root in dd.parents:
                try:
                    dd.rmdir()
                except OSError:
                    pass
        (env.installed / f"{n}.json").unlink()
        say(f"removed {n}")
    if getattr(a, "autoremove", False):
        installed = load_installed(env)
        keep, stack = set(), [n for n, d in installed.items() if d.get("explicit")]
        while stack:
            n = stack.pop()
            if n not in keep and n in installed:
                keep.add(n)
                stack.extend(installed[n]["deps"])
        orphans = [n for n in installed if n not in keep]
        if orphans:
            say("autoremove: " + " ".join(orphans))
            cmd_remove(env, argparse.Namespace(packages=orphans, force=True, autoremove=False))


def cmd_upgrade(env, a):
    index, installed = load_index(env), load_installed(env)
    todo = [n for n, d in installed.items()
            if n in index and vkey(index[n]["version"]) > vkey(d["version"])]
    if not todo:
        return say("everything is up to date")
    say("upgrading: " + " ".join(f"{n} {installed[n]['version']} -> {index[n]['version']}"
                                 for n in todo))
    order = list(dict.fromkeys(resolve(index, installed, todo) + todo))
    files = [(n, download(env, index[n])) for n in order]
    for n, f in files:
        rec = install_file(env, f, False, installed)
        say(f"ok     {rec['name']} {rec['version']}")


def cmd_search(env, a):
    q, inst = a.text.lower(), load_installed(env)
    for n, p in sorted(load_index(env).items()):
        if q in n.lower() or q in p.get("desc", "").lower():
            say(f"{n} {p['version']} {'[installed]' if n in inst else ''}\n    {p.get('desc', '')}")


def cmd_list(env, a):
    for n, d in sorted(load_installed(env).items()):
        say(f"{n} {d['version']}")


def cmd_info(env, a):
    inst, idx = load_installed(env), load_index(env)
    p = idx.get(a.package) or inst.get(a.package)
    if not p:
        raise MoError(f"unknown package {a.package}")
    say(f"name:      {a.package}\nversion:   {p['version']}\ndesc:      {p.get('desc', '')}\n"
        f"deps:      {' '.join(p.get('deps', [])) or '-'}\n"
        f"installed: {inst[a.package]['version'] if a.package in inst else 'no'}")


def cmd_files(env, a):
    d = load_installed(env).get(a.package)
    if not d:
        raise MoError(f"{a.package} is not installed")
    for f in d["files"]:
        say("/" + f)


def cmd_owns(env, a):
    rel = a.path.lstrip("/")
    for n, d in load_installed(env).items():
        if rel in d["files"]:
            return say(f"{a.path} is owned by {n} {d['version']}")
    raise MoError("no package owns that path")


def cmd_pack(env, a):
    src = Path(a.dir)
    meta = {"name": a.name, "version": a.version, "desc": a.desc, "deps": a.dep,
            "config": a.config, "post_install": a.post_install}
    data = json.dumps(meta).encode()
    with tarfile.open(a.output, "w:xz", preset=6) as tar:
        ti = tarfile.TarInfo(INFO)
        ti.size = len(data)
        tar.addfile(ti, io.BytesIO(data))
        for p in sorted(src.rglob("*")):
            ti = tar.gettarinfo(str(p), arcname=str(p.relative_to(src)))
            ti.uid = ti.gid = 0
            ti.uname = ti.gname = "root"
            if ti.isreg():
                with open(p, "rb") as f:
                    tar.addfile(ti, f)
            else:
                tar.addfile(ti)
    say(f"packed {a.output} ({os.path.getsize(a.output) / 1e6:.2f} MB)")


def cmd_repo_index(env, a):
    d, pkgs = Path(a.dir), {}
    for f in sorted(d.glob("*.mo")):
        with tarfile.open(f) as tar:
            m = json.loads(tar.extractfile(INFO).read())
        if m["name"] in pkgs and vkey(pkgs[m["name"]]["version"]) > vkey(m["version"]):
            continue
        pkgs[m["name"]] = {"version": m["version"], "desc": m.get("desc", ""),
                           "deps": m.get("deps", []), "file": f.name,
                           "sha256": sha256(f), "size": f.stat().st_size}
    (d / "index.json").write_text(json.dumps({"packages": pkgs}, indent=1))
    say(f"indexed {len(pkgs)} packages")


def main(argv=None):
    ap = argparse.ArgumentParser(prog="mo", description="KingKong package manager")
    ap.add_argument("--root", default=os.environ.get("MO_ROOT", "/"))
    ap.add_argument("-y", "--yes", action="store_true")
    ap.add_argument("--version", action="version", version=f"mo {VERSION}")
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("update").set_defaults(fn=cmd_update)
    s = sp.add_parser("install", aliases=["add"])
    s.add_argument("packages", nargs="+")
    s.set_defaults(fn=cmd_install)
    s = sp.add_parser("remove", aliases=["rm"])
    s.add_argument("packages", nargs="+")
    s.add_argument("--force", action="store_true")
    s.add_argument("--autoremove", action="store_true")
    s.set_defaults(fn=cmd_remove)
    sp.add_parser("upgrade").set_defaults(fn=cmd_upgrade)
    s = sp.add_parser("search"); s.add_argument("text"); s.set_defaults(fn=cmd_search)
    sp.add_parser("list").set_defaults(fn=cmd_list)
    for nm, fn, arg in (("info", cmd_info, "package"), ("files", cmd_files, "package"),
                        ("owns", cmd_owns, "path")):
        s = sp.add_parser(nm); s.add_argument(arg); s.set_defaults(fn=fn)
    s = sp.add_parser("pack")
    s.add_argument("dir"); s.add_argument("--name", required=True)
    s.add_argument("--version", required=True); s.add_argument("--desc", default="")
    s.add_argument("--dep", action="append", default=[])
    s.add_argument("--config", action="append", default=[])
    s.add_argument("--post-install", default="")
    s.add_argument("-o", "--output", required=True)
    s.set_defaults(fn=cmd_pack)
    s = sp.add_parser("repo-index"); s.add_argument("dir"); s.set_defaults(fn=cmd_repo_index)

    a = ap.parse_args(argv)
    env = Env(a.root)
    mutating = a.cmd in ("update", "install", "add", "remove", "rm", "upgrade")
    try:
        if a.cmd in ("pack", "repo-index"):
            a.fn(env, a)
        elif mutating:
            if os.geteuid() != 0 and str(env.root) == "/":
                raise MoError("this command needs root")
            env.ensure()
            with Lock(env):
                a.fn(env, a)
        else:
            a.fn(env, a)
    except (MoError, OSError, tarfile.TarError, json.JSONDecodeError) as e:
        print(f"mo: error: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
