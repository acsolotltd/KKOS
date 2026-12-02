name=libXfixes version=6.0.1 deps="musl libX11 xorgproto" desc="X Fixes extension library"
url=https://www.x.org/releases/individual/lib/libXfixes-6.0.1.tar.xz
build() {
    xorg_autotools
}
