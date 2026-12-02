name=libXext version=1.3.6 deps="musl libX11" desc="X extensions library"
url=https://www.x.org/releases/individual/lib/libXext-1.3.6.tar.xz
build() { xorg_autotools; }
