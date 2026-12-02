name=libXft version=2.3.8 deps="musl libX11 libXrender fontconfig freetype" desc="X FreeType font library"
url=https://www.x.org/releases/individual/lib/libXft-2.3.8.tar.xz
build() { xorg_autotools; }
