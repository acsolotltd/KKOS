#!/usr/bin/env bash
# Writes MANIFEST.sha256: a checksum of every release file (not work/, not the manifest itself).
cd "${1:-$(dirname "$0")/..}"
find . -type f ! -path './work/*' ! -path './.git/*' ! -name MANIFEST.sha256 ! -name '*.pyc' ! -path '*/__pycache__/*' \
    | sed 's|^\./||' | LC_ALL=C sort | xargs -d '\n' sha256sum > MANIFEST.sha256
echo "manifest: $(wc -l < MANIFEST.sha256) files"
