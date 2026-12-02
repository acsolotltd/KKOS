#!/usr/bin/env bash
# The complete build, in order. Resumable (finished packages are cached in work/repo) and it stops at the
# first failing step with the reason on screen.
#
#   build/build-all.sh               everything: server, then desktop stages x1 -> x2 -> xfce
#   build/build-all.sh --dry-run     show the plan only
#   STAGES="x1" build/build-all.sh   only some desktop stages     SKIP_BOOT_TESTS=1: skip the QEMU boot tests
#   SKIP_DESKTOP=1 build/build-all.sh   server only
cd "$(dirname "$0")/.."
export WORK="${WORK:-$PWD/work}"
STAGES="${STAGES:-x1 x2 xfce}"
DRY=0; [ "${1:-}" = "--dry-run" ] && DRY=1
T0=$(date +%s); N=0; DONE=()
echo "KingKong build $(cat VERSION 2>/dev/null)"

step() {   # step "title" command...
    local title=$1; shift; N=$((N+1))
    printf '\n\033[1;36m[%d] %s\033[0m\n' "$N" "$title"
    [ $DRY = 1 ] && { echo "    would run: $*"; return 0; }
    local t=$(date +%s)
    if "$@"; then
        DONE+=("$title  ($(( $(date +%s) - t ))s)")
    else
        printf '\n\033[1;31mSTOPPED at step %d: %s\033[0m\n' "$N" "$title"
        echo "Logs: $WORK/logs/   (the failing package printed its first error above)"
        echo "After fixing, run the same command again: finished packages are cached."
        exit 1
    fi
}
boot_ok() { [ "${SKIP_BOOT_TESTS:-0}" != 1 ] && command -v qemu-system-x86_64 >/dev/null; }

step "files match the release" build/verify.sh
step "host tools"        build/check-host.sh "$([ "${SKIP_DESKTOP:-0}" = 1 ] || echo desktop)"
step "unit tests"        bash -c 'python3 tests/test_mo.py && python3 tests/test_installer.py && python3 tests/test_scripts.py'
step "recipe graph"      build/check-recipes.sh kingkong-server kingkong-desktop
step "toolchain"         build/toolchain.sh
step "server image"      build/image.sh server
boot_ok && step "server boot test" tests/boot_test.sh work/KingKong-server.iso
if [ "${SKIP_DESKTOP:-0}" != 1 ]; then
    for st in $STAGES; do
        step "desktop image ($st)"  bash -c "DESKTOP_STAGE=$st build/image.sh desktop && cp work/KingKong-desktop.iso work/KingKong-desktop-$st.iso"
        boot_ok && step "desktop boot test ($st)" tests/boot_test.sh work/KingKong-desktop.iso desktop
    done
fi

[ $DRY = 1 ] && { echo; echo "(dry run: nothing was built)"; exit 0; }
printf '\n\033[1;32mALL DONE\033[0m in %d min\n' $(( ($(date +%s) - T0) / 60 ))
printf '  %s\n' "${DONE[@]}"
echo; echo "Images:"; ls -lh work/KingKong-*.iso 2>/dev/null | awk '{print "  " $5 "  " $NF}'
echo; echo "Try:  make run | make run-desktop | make vm-install-desktop"
