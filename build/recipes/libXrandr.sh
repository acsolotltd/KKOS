name=libXrandr version=1.5.4 deps="musl libX11 libXext libXrender" desc="X RandR extension library"
url=https://www.x.org/releases/individual/lib/libXrandr-1.5.4.tar.xz
build() {
    xorg_autotools
}
