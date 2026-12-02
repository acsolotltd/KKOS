#!/usr/bin/env bash
# write-usb.sh ISO /dev/sdX : write an ISO to a USB stick, with safety checks, then verify it.
#   KK_TEST=1 allows a loop device (for testing)      FORCE=1 allows a disk that does not look like a USB stick
set -euo pipefail
ISO=${1:-}; DEV=${2:-}
die() { echo "write-usb: $*" >&2; exit 1; }
[ -f "$ISO" ] || die "usage: $0 work/KingKong-desktop.iso /dev/sdX  (ISO not found: '$ISO')"
[ -b "$DEV" ] || die "'$DEV' is not a block device"
SUDO=""; [ "$(id -u)" = 0 ] || SUDO="sudo"
type=$(lsblk -dno TYPE "$DEV" 2>/dev/null || true)
if [ "$type" != disk ]; then
    [ "${KK_TEST:-0}" = 1 ] && [ "$type" = loop ] || die "$DEV is a '$type', not a whole disk (use /dev/sdX, not /dev/sdX1)"
fi
lsblk -no MOUNTPOINT "$DEV" 2>/dev/null | grep -q . && die "$DEV (or a partition of it) is mounted: unmount it first"
rootsrc=$(findmnt -no SOURCE / 2>/dev/null || true)
rootdisk=$(lsblk -no PKNAME "$rootsrc" 2>/dev/null | head -1 || true)
[ -n "$rootdisk" ] && [ "/dev/$rootdisk" = "$DEV" ] && die "$DEV is the disk this computer is running from"
if [ "${KK_TEST:-0}" != 1 ] && [ "${FORCE:-0}" != 1 ]; then
    [ "$(lsblk -dno RM "$DEV")" = 1 ] || [ "$(lsblk -dno TRAN "$DEV")" = usb ] || die "$DEV does not look like a USB stick (removable=0, not on USB). FORCE=1 to override"
    size=$(lsblk -dbno SIZE "$DEV"); [ "$size" -le $((256*1024**3)) ] || die "$DEV is larger than 256 GiB: not a USB stick? FORCE=1 to override"
fi
isosize=$(stat -c %s "$ISO"); devsize=$(lsblk -dbno SIZE "$DEV")
[ "$devsize" -ge "$isosize" ] || die "$DEV ($devsize bytes) is smaller than the ISO ($isosize bytes)"
echo "About to ERASE:"; lsblk -o NAME,SIZE,MODEL,TRAN,RM "$DEV" | sed 's/^/    /'
if [ "${KK_TEST:-0}" != 1 ]; then
    read -r -p "Type the device name ($DEV) to confirm: " ans
    [ "$ans" = "$DEV" ] || die "not confirmed; nothing was written"
fi
$SUDO dd if="$ISO" of="$DEV" bs=4M conv=fsync status=progress
sync
echo "verifying..."
$SUDO cmp -n "$isosize" "$ISO" "$DEV" && echo "OK: $DEV now holds $(basename "$ISO") and is verified. Boot it in UEFI mode, Secure Boot off."
