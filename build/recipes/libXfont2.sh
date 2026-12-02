name=libXfont2 version=2.0.7 deps="musl freetype libfontenc xtrans zlib" desc="X font library"
url=https://www.x.org/releases/individual/lib/libXfont2-2.0.7.tar.xz
build() { xorg_autotools --without-bzip2; }
