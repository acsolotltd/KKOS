name=libXtst version=1.2.5 deps="musl libX11 libXext libXi" desc="X record/test extension library"
url=https://www.x.org/releases/individual/lib/libXtst-1.2.5.tar.xz
build() {
    xorg_autotools
}
