#!/usr/bin/env bash
# boot_test.sh ISO [desktop]: boots headless in QEMU; checks the login prompt + logo.
# For the desktop edition it also checks that Xorg and the session started and stayed up.
ISO=${1:-work/KingKong-server.iso}; ED=${2:-server}; LOG=$(mktemp)
ACC=(); [ -w /dev/kvm ] && ACC=(-enable-kvm -cpu host)
GFX=(); [ "$ED" = desktop ] && GFX=(-device virtio-vga -device qemu-xhci -device usb-kbd -device usb-tablet)
qemu-system-x86_64 "${ACC[@]}" -m 3G -display none "${GFX[@]}" -serial file:"$LOG" -monitor none \
    -cdrom "$ISO" -boot d -nic user & Q=$!
for i in $(seq 1 300); do grep -q 'login:' "$LOG" 2>/dev/null && break; sleep 1; done
rc=0
grep -q 'login:' "$LOG" && echo "PASS: reached login prompt" || { echo "FAIL: no login prompt"; tail -30 "$LOG"; rc=1; }
grep -q '|_|\\_\\ |___|' "$LOG" && echo "PASS: logo displayed" || echo "WARN: logo not seen"
if [ "$ED" = desktop ] && [ $rc = 0 ]; then
    sleep 25
    grep -q '\[kk\] starting desktop session' "$LOG" && echo "PASS: Xorg started, desktop session launched" \
        || { echo "FAIL: desktop session did not start"; grep '\[kk\]' "$LOG" | tail; rc=1; }
    grep -q '\[kk\] session ended' "$LOG" && { echo "FAIL: session ended early"; grep -A15 '\[kk\] session ended\|Xorg failed' "$LOG" | tail -20; rc=1; }
fi
kill $Q 2>/dev/null; exit $rc
