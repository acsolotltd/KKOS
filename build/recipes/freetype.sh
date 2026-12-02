name=freetype version=2.13.3 deps="musl zlib" desc="font rendering library"
url=https://download.savannah.gnu.org/releases/freetype/freetype-2.13.3.tar.xz
build() { CC_BUILD=gcc autotools --with-harfbuzz=no --with-brotli=no --with-bzip2=no --with-png=no; }
