name=libXcursor version=1.2.3 deps="musl libX11 libXrender libXfixes" desc="X cursor library"
url=https://www.x.org/releases/individual/lib/libXcursor-1.2.3.tar.xz
build() {
    xorg_autotools
}
