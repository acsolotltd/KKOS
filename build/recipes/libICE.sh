name=libICE version=1.1.1 deps="musl xtrans xorgproto" desc="Inter-Client Exchange library"
url=https://www.x.org/releases/individual/lib/libICE-1.1.1.tar.xz
build() {
    xorg_autotools
}
