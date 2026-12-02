name=libXau version=1.0.11 deps="musl xorgproto" desc="X authorization library"
url=https://www.x.org/releases/individual/lib/libXau-1.0.11.tar.xz
build() { xorg_autotools; }
