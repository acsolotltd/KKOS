#!/usr/bin/env bash
# verify.sh : is this folder exactly the release it claims to be?  (SKIP_VERIFY=1 to continue anyway)
cd "$(dirname "$0")/.."
ver=$(cat VERSION 2>/dev/null || echo "unknown")
if [ ! -f MANIFEST.sha256 ]; then
    echo "verify: no MANIFEST.sha256: this folder predates the verifier, so it is an OLD copy. Apply the latest update."
    [ "${SKIP_VERIFY:-0}" = 1 ] && exit 0; exit 1
fi
changed=$(sha256sum -c MANIFEST.sha256 2>&1 | grep -v ': OK$' | grep -v 'WARNING' | sed 's/: FAILED open or read/  (missing)/; s/: FAILED$/  (differs from the release)/')
extra=$(comm -13 <(awk '{print $2}' MANIFEST.sha256 | sort) \
    <(find build tests overlay overlay-desktop installer mo profiles -type f ! -name '*.pyc' ! -path '*/__pycache__/*' | LC_ALL=C sort))
if [ -z "$changed" ] && [ -z "$extra" ]; then
    echo "verify: OK. $(wc -l < MANIFEST.sha256) files match release $ver"; exit 0
fi
echo "verify: this folder does NOT match release $ver:"
[ -n "$changed" ] && echo "$changed" | sed 's/^/    /'
[ -n "$extra" ] && { echo "  left over from another version (not in this release):"; echo "$extra" | sed 's/^/    /'; }
echo "  Fix: re-apply the latest update (cp -a over this folder), delete the leftovers, then run again."
echo "  (If you edited these files on purpose: SKIP_VERIFY=1 make ...)"
[ "${SKIP_VERIFY:-0}" = 1 ] && exit 0; exit 1
