name=busybox version=1.37.0 deps="musl xz e2fsprogs" desc="core userland: shell, init, coreutils, networking, mount, vi..."
url=https://busybox.net/downloads/busybox-1.37.0.tar.bz2
build() {
    make defconfig CROSS_COMPILE="$TARGET-"
    # tc applet is broken against new kernel headers; drop it
    sed -i 's/^CONFIG_TC=y/# CONFIG_TC is not set/' .config
    sed -i 's/^# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config   # static: works with no libc present
    make -j"$JOBS" CROSS_COMPILE="$TARGET-" CFLAGS="$CFLAGS" LDFLAGS="$LDFLAGS"
    install -Dm755 busybox "$DESTDIR/usr/bin/busybox"
    # merged-usr: /bin, /sbin and /usr/sbin all resolve to /usr/bin
    for a in $(./busybox --list); do
        case "$a" in
            busybox) continue ;;
            xz|unxz|xzcat|lzma|unlzma|lzcat) continue ;;   # the real xz package owns these (it can compress too)
            mke2fs|mkfs.ext2|mkfs.ext3|mkfs.ext4|e2fsck|fsck.ext2|fsck.ext3|fsck.ext4|tune2fs|resize2fs|e2label|dumpe2fs) continue ;;   # e2fsprogs owns these
        esac
        ln -s busybox "$DESTDIR/usr/bin/$a"
    done
    chmod u+s "$DESTDIR/usr/bin/busybox" 2>/dev/null || true
}
