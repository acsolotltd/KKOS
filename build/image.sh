#!/usr/bin/env bash
# Assemble a bootable live ISO from the .mo packages in $REPO.   image.sh server|desktop
set -euo pipefail
. "$(dirname "$0")/lib.sh"
EDITION=${1:-server}
RFS="$WORK/rootfs-$EDITION" ISO="$WORK/iso-$EDITION" OUT="$WORK/KingKong-$EDITION.iso"
MO="$HOST_PYTHON3 $ROOT/mo/mo.py --root $RFS -y"

# fail early and clearly if the edition depends on recipes that have not been written yet
missing=""
for d in $( . "$ROOT/build/recipes/kingkong-$EDITION.sh"; echo $deps ); do   # evaluated, so DESKTOP_STAGE applies
    [ -f "$ROOT/build/recipes/$d.sh" ] || missing="$missing $d"
done
if [ -n "$missing" ]; then
    echo "The $EDITION edition is not finished: missing recipes:$missing" >&2
    echo "See profiles/desktop.md for the plan. The server edition is complete: make server" >&2
    exit 1
fi
[ "$EDITION" = desktop ] && rm -f "$REPO/kingkong-desktop-1.0-$REL.mo"   # deps depend on DESKTOP_STAGE
"$ROOT/build/mobuild.sh" linux "kingkong-$EDITION"
rm -rf "$RFS" "$ISO"; mkdir -p "$RFS/etc/mo" "$ISO"/{boot/grub,kingkong}

# 1. rootfs = nothing but mo packages
printf '[[repos]]\nname="local"\nurl="%s"\n' "$REPO" > "$RFS/etc/mo/mo.toml"
$MO update
$MO install "kingkong-$EDITION"
cp "$ROOT/overlay/etc/mo/mo.toml" "$RFS/etc/mo/mo.toml"          # installed system uses the real mirror
find "$RFS/etc" -name '*.monew' -delete
sed -i "s/server edition/$EDITION edition/" "$RFS/etc/logo" "$RFS/etc/motd"
rm -rf "$RFS"/var/cache/mo/* "$RFS"/var/lib/mo/indexes/*

# GTK/XFCE data caches (compiled on the build host, shipped in the image)
if [ "$EDITION" = desktop ]; then
    [ -d "$RFS/usr/share/glib-2.0/schemas" ] && glib-compile-schemas "$RFS/usr/share/glib-2.0/schemas"
    [ -d "$RFS/usr/share/mime" ] && command -v update-mime-database >/dev/null && update-mime-database "$RFS/usr/share/mime" >/dev/null
    if command -v gtk-update-icon-cache >/dev/null; then
        for d in "$RFS"/usr/share/icons/*/; do [ -d "$d" ] && gtk-update-icon-cache -q -t -f "$d" || true; done
    fi
fi

# 2. root password (hashed at build time; users must change it)
PW=${KK_ROOT_PASSWORD:-kingkong}
printf 'root:%s:19000:0:99999:7:::\n' "$(openssl passwd -6 "$PW")" > "$RFS/etc/shadow"; chmod 600 "$RFS/etc/shadow"
cp "$RFS/etc/os-release" "$RFS/usr/lib/os-release"

# 3. kernel + initramfs (static busybox only: no libc needed here)
"$HOST_PYTHON3" - <<PY
import tarfile, glob
t = tarfile.open(sorted(glob.glob("$REPO/linux-*.mo"))[-1]); t.extract("boot/vmlinuz", "$ISO", filter="data")
PY
IR="$WORK/initramfs"; rm -rf "$IR"; mkdir -p "$IR"/{bin,dev,proc,sys}
cp "$RFS/usr/bin/busybox" "$IR/bin/busybox"
file "$IR/bin/busybox" 2>/dev/null | grep -q 'statically linked' || log "WARNING: busybox is not static; initramfs may not boot"
install -m755 "$ROOT/build/initramfs-init" "$IR/init"
sed -i "s/server edition/$EDITION edition/" "$IR/init"
( cd "$IR" && find . | cpio -o -H newc --quiet | gzip -9 ) > "$ISO/boot/initrd.gz"

# 4. squashfs (-all-root: files owned by root regardless of who ran the build) + bootloader
mksquashfs "$RFS" "$ISO/kingkong/rootfs.squashfs" -comp xz -Xbcj x86 -b 1M -noappend -all-root -quiet
cat > "$ISO/boot/grub/grub.cfg" <<GRUB
set timeout=8
set default=0
# console order: serial first, screen LAST (the last console= is where init writes; tty0 = the screen)
menuentry "KingKong $EDITION" { linux /boot/vmlinuz console=ttyS0,115200 console=tty0 loglevel=4; initrd /boot/initrd.gz }
menuentry "KingKong $EDITION (verbose: show every kernel message)" { linux /boot/vmlinuz console=ttyS0,115200 console=tty0 loglevel=7; initrd /boot/initrd.gz }
menuentry "KingKong $EDITION (compatibility: IOMMU off, no USB/NVMe power saving)" { linux /boot/vmlinuz console=ttyS0,115200 console=tty0 loglevel=7 iommu=off pci=nommconf usbcore.autosuspend=-1 nvme_core.default_ps_max_latency_us=0; initrd /boot/initrd.gz }
menuentry "KingKong $EDITION (debug: stop in the boot shell)" { linux /boot/vmlinuz console=ttyS0,115200 console=tty0 loglevel=7 kk.debug=1; initrd /boot/initrd.gz }
GRUB
grub-mkrescue -o "$OUT" "$ISO" -- -volid KINGKONG >/dev/null 2>&1 || die "grub-mkrescue failed (need xorriso, mtools, grub-pc-bin, grub-efi-amd64-bin)"

# 5. size budget
iso_mb=$(( $(stat -c %s "$OUT") / 1048576 )); rfs_mb=$(du -sm "$RFS" | cut -f1)
log "built $OUT: ISO ${iso_mb} MB, installed rootfs ${rfs_mb} MB (limit ${MAX_SIZE_MB} MB)"
[ "$rfs_mb" -le "$MAX_SIZE_MB" ] || die "rootfs exceeds ${MAX_SIZE_MB} MB"
