#!/usr/bin/env bash
# Lists every file claimed by more than one package in work/repo (mo refuses to install those).
cd "$(dirname "$0")/.." && python3 - <<'PY'
import tarfile, glob, collections, os
own = collections.defaultdict(list)
for f in sorted(glob.glob(os.environ.get("REPO", "work/repo") + "/*.mo")):
    with tarfile.open(f) as t:
        for m in t.getmembers():
            if not m.isdir() and m.name != ".MOINFO":
                own[m.name].append(os.path.basename(f))
bad = {k: v for k, v in own.items() if len(v) > 1}
for k, v in sorted(bad.items()): print(f"/{k}: {', '.join(v)}")
print(f"{len(bad)} conflicting file(s)")
raise SystemExit(1 if bad else 0)
PY
