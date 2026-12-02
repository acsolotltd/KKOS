#!/usr/bin/env bash
# Stage 0: install a prebuilt musl cross-compiler into work/toolchain (takes ~1 minute).
set -euo pipefail
NEED_TOOLCHAIN=0 . "$(dirname "$0")/lib.sh"
ls "$TOOLCHAIN"/bin/*musl-gcc >/dev/null 2>&1 && { log "toolchain already installed"; exit 0; }

tarball="$TOOLCHAIN_TARBALL"
if [ -z "$tarball" ]; then
    # reuse anything already sitting in work/src, else download
    for u in $TOOLCHAIN_URLS; do
        f="$SRC/$(basename "$u")"
        [ -s "$f" ] && { tarball="$f"; break; }
    done
fi
if [ -z "$tarball" ]; then
    for u in $TOOLCHAIN_URLS; do
        f="$SRC/$(basename "$u")"
        log "download $u"
        if curl -fL --retry 3 --connect-timeout 20 -o "$f.part" "$u"; then mv "$f.part" "$f"; tarball="$f"; break; fi
        rm -f "$f.part"; log "failed, trying next mirror"
    done
fi
[ -n "$tarball" ] && [ -s "$tarball" ] || {
    echo "ERROR: could not download a toolchain. Download one manually (e.g. x86_64-linux-musl-cross.tgz"
    echo "from musl.cc) into $SRC/ or run: TOOLCHAIN_TARBALL=/path/to/file build/toolchain.sh" >&2; exit 1; }

log "sha256 $(sha256sum "$tarball" | cut -d' ' -f1)  $(basename "$tarball")"
rm -rf "$TOOLCHAIN"; mkdir -p "$TOOLCHAIN"
tar -xf "$tarball" -C "$TOOLCHAIN" --strip-components=1
[ -x "$TOOLCHAIN/relocate-sdk.sh" ] && (cd "$TOOLCHAIN" && ./relocate-sdk.sh)   # Bootlin needs this
gcc_bin=$(ls "$TOOLCHAIN"/bin/*musl-gcc | head -1) || die "no *-musl-gcc in the toolchain"
log "toolchain ready: $gcc_bin ($("$gcc_bin" --version | head -1))"
