name=libxml2 version=2.13.5 deps="musl zlib" desc="XML library"
url=https://download.gnome.org/sources/libxml2/2.13/libxml2-2.13.5.tar.xz
build() {
    autotools --without-python --without-lzma --without-icu --without-readline --without-history
}
