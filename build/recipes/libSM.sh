name=libSM version=1.2.4 deps="musl libICE xtrans" desc="Session Management library"
url=https://www.x.org/releases/individual/lib/libSM-1.2.4.tar.xz
build() {
    xorg_autotools --without-libuuid
}
