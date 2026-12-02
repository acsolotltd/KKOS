# NOTE: needs host gperf
name=eudev version=3.2.14 deps="musl" desc="udev device manager (udevd, udevadm, libudev)"
url=https://github.com/eudev-project/eudev/releases/download/v3.2.14/eudev-3.2.14.tar.gz
build() {
    autotools --with-rootprefix=/usr --with-rootlibdir=/usr/lib --disable-hwdb --disable-manpages \
        --disable-kmod --disable-selinux --disable-introspection --disable-rule-generator --disable-mtd_probe
}
