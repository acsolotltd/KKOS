name=e2fsprogs version=1.47.2 deps="musl" desc="ext2/3/4 filesystem tools: mke2fs, e2fsck, tune2fs, resize2fs"
url=https://mirrors.edge.kernel.org/pub/linux/kernel/people/tytso/e2fsprogs/v1.47.2/e2fsprogs-1.47.2.tar.xz
build() {
    # needs native helper tools during the build (compile_et, mk_cmds...): tell it the build compiler
    BUILD_CC=gcc BUILD_CFLAGS= BUILD_LDFLAGS= BUILD_CPPFLAGS= \
    autotools --with-root-prefix=/usr --disable-nls --disable-fsck --enable-libblkid --enable-libuuid \
        --disable-uuidd --disable-defrag --disable-fuse2fs --disable-e2initrd-helper \
        --with-crond-dir=no --with-systemd-unit-dir=no --with-udev-rules-dir=no
    # keep only what we need; names busybox also has (blkid, fsck, chattr...) stay busybox's
    local keep=" mke2fs mkfs.ext2 mkfs.ext3 mkfs.ext4 e2fsck fsck.ext2 fsck.ext3 fsck.ext4 tune2fs resize2fs e2label dumpe2fs "
    local d f
    for d in usr/bin usr/sbin sbin bin; do
        for f in "$DESTDIR/$d"/*; do
            { [ -e "$f" ] || [ -L "$f" ]; } || continue
            case "$keep" in *" $(basename "$f") "*) ;; *) rm -f "$f" ;; esac
        done
    done
    rm -rf "$DESTDIR"/usr/lib/e2fsprogs "$DESTDIR"/etc/e2scrub.conf
}
