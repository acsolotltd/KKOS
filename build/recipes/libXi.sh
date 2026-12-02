name=libXi version=1.8.2 deps="musl libX11 libXext libXfixes" desc="X Input extension library"
url=https://www.x.org/releases/individual/lib/libXi-1.8.2.tar.xz
build() {
    xorg_autotools
}
