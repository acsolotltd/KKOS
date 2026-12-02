#!/usr/bin/env bash
# mobuild <recipe>...  -- build recipes (and their deps) into $REPO as .mo packages.
#  * every package logs to work/logs/<pkg>.log
#  * on failure the FIRST real error is printed (not just the last lines of parallel noise)
#  * a failed parallel build is retried once serially: this clears build races and puts the real error last
set -euo pipefail
. "$(dirname "$0")/lib.sh"
RECIPES="$ROOT/build/recipes"
LOGS="$WORK/logs"; mkdir -p "$LOGS"

recipe_var() { ( . "$RECIPES/$1.sh"; eval "echo \${$2:-}" ); }

run_build() {   # run_build <recipe>   (runs in its own subshell)
    (
        set -e          # errexit was switched off by the caller (to read the pipeline status); the build itself must stop on error
        . "$RECIPES/$1.sh"
        export DESTDIR="$BUILD/$name-dest"
        rm -rf "$DESTDIR"; mkdir -p "$DESTDIR"
        if [ -n "${url:-}" ]; then
            tarball=$(fetch "$url" "${sha256:-}"); unpack "$tarball"; cd "$srcdir"
        else
            cd "$ROOT"
        fi
        build
        if [ "${native:-0}" = 1 ]; then touch "$REPO/.native-$name"; else mkpkg; fi
    )
}

first_error() {   # first_error LOGFILE: the earliest REAL error with context; make's own "*** [" lines only as a fallback
    local strong='fatal error:|(^|[^[:alnum:]])error:|not a valid libtool|configure: error|CMake Error|meson.build:[0-9]+:[0-9]+: ERROR|undefined reference|cannot find -l|No rule to make target|^ERROR|^mo: error|Exception:|Traceback|command not found|: not found|No such file or directory|cannot execute'
    grep -n -m1 -B10 -A12 -E "$strong" "$1" | cut -c1-200 \
        || grep -n -m1 -B10 -A6 -E '\*\*\* \[' "$1" | cut -c1-200 \
        || tail -n 25 "$1"
}

build_one() {
    local r=$1
    [ -f "$RECIPES/$r.sh" ] || die "no recipe: $r"
    # always visit dependencies first: a cached package must not hide a missing dependency
    for d in $(recipe_var "$r" builddeps) $(recipe_var "$r" deps); do build_one "$d"; done
    local ver; ver=$(recipe_var "$r" version)
    if { [ -f "$REPO/$r-$ver-$REL.mo" ] || [ -f "$REPO/.native-$r" ]; } && [ "${FORCE:-0}" != 1 ]; then return 0; fi
    sysroot_clean
    log "building $r   (log: $LOGS/$r.log)   [KingKong build $KK_VERSION]"
    local rc L="$LOGS/$r.log"
    set +e; run_build "$r" 2>&1 | tee "$L"; rc=${PIPESTATUS[0]}; set -e
    if [ "$rc" != 0 ]; then
        if [ "${JOBS:-1}" -gt 1 ] && ! grep -q 'could not download' "$L"; then
            log "$r failed with $JOBS parallel jobs; retrying once serially (clears build races)"
            L="$LOGS/$r.serial.log"
            set +e; JOBS=1 run_build "$r" 2>&1 | tee "$L"; rc=${PIPESTATUS[0]}; set -e
            if [ "$rc" = 0 ]; then log "$r built OK when run serially"; return 0; fi
        fi
        {
            echo; echo "=================== BUILD FAILED: $r ==================="
            echo "first error:"; first_error "$L"
            echo "-------------------------------------------------------------"
            echo "full log : $L"
            echo "build dir: $BUILD/$r   (re-run by hand: cd there; make -j1)"
        } >&2
        exit 1
    fi
}
for r in "$@"; do build_one "$r"; done
"$HOST_PYTHON3" "$ROOT/mo/mo.py" repo-index "$REPO"
