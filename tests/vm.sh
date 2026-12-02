#!/usr/bin/env bash
# vm.sh install|boot [server|desktop]
#   install : boot the live ISO (UEFI) with a blank virtual disk, so you can run kk-install
#   boot    : boot the installed disk (no ISO)
set -euo pipefail
cd "$(dirname "$0")/.."
ED=${2:-server}; ISO=work/KingKong-$ED.iso DISK=work/test-disk-$ED.img
CODE=$(ls /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/ovmf/OVMF.fd 2>/dev/null | head -1 || true)
[ -n "$CODE" ] || { echo "UEFI firmware not found: sudo apt install ovmf"; exit 1; }
VARS=work/ovmf-vars-$ED.fd
case "$CODE" in
  *OVMF_CODE*) V=$(ls /usr/share/OVMF/OVMF_VARS_4M.fd /usr/share/OVMF/OVMF_VARS.fd 2>/dev/null | head -1)
               [ -f "$VARS" ] || cp "$V" "$VARS"
               FW=(-drive if=pflash,format=raw,readonly=on,file="$CODE" -drive if=pflash,format=raw,file="$VARS") ;;
  *)           FW=(-bios "$CODE") ;;
esac
ACC=(); [ -w /dev/kvm ] && ACC=(-enable-kvm -cpu host)
GFX=(); [ "$ED" = desktop ] && GFX=(-device virtio-vga -device qemu-xhci -device usb-kbd -device usb-tablet)
[ -f "$DISK" ] || truncate -s 16G "$DISK"
COMMON=(-m 3G "${ACC[@]}" "${FW[@]}" "${GFX[@]}" -drive file="$DISK",format=raw,if=virtio -nic user)
case "${1:-}" in
  install) exec qemu-system-x86_64 "${COMMON[@]}" -cdrom "$ISO" -boot d ;;
  boot)    exec qemu-system-x86_64 "${COMMON[@]}" ;;
  *) echo "usage: $0 install|boot [server|desktop]"; exit 1 ;;
esac
