name=libXinerama version=1.1.5 deps="musl libX11 libXext" desc="Xinerama extension library"
url=https://www.x.org/releases/individual/lib/libXinerama-1.1.5.tar.xz
build() {
    xorg_autotools
}
