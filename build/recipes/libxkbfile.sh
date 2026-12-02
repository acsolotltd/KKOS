name=libxkbfile version=1.1.3 deps="musl libX11" desc="XKB file library"
url=https://www.x.org/releases/individual/lib/libxkbfile-1.1.3.tar.xz
build() { xorg_autotools; }
