name=libXres version=1.2.2 deps="musl libX11 libXext" desc="X resource usage library"
url=https://www.x.org/releases/individual/lib/libXres-1.2.2.tar.xz
build() {
    xorg_autotools
}
