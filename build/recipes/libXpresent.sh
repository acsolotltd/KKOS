name=libXpresent version=1.0.1 deps="musl libX11 libXext libXfixes libXrandr" desc="X Present extension library"
url=https://www.x.org/releases/individual/lib/libXpresent-1.0.1.tar.xz
build() {
    xorg_autotools
}
