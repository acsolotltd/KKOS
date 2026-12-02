name=kingkong-base version=1.0 url="" deps="musl busybox"
desc="filesystem layout, init scripts, /etc defaults"
config="etc/passwd etc/shadow etc/group etc/hostname etc/fstab etc/inittab etc/profile etc/motd etc/mo/mo.toml etc/resolv.conf"
build() {
    cd "$DESTDIR"
    mkdir -p usr/{bin,lib,share} boot dev proc sys run tmp var/{log,lib,cache} root home etc/init.d mnt opt
    chmod 1777 tmp; chmod 700 root
    ln -s usr/bin bin; ln -s usr/bin sbin; ln -s usr/lib lib; ln -s bin usr/sbin
    cp -a "$ROOT/overlay/." "$DESTDIR/"
    chmod 755 etc/init.d/*
}
