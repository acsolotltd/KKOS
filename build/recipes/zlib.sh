name=zlib version=1.3.1 deps="musl" desc="zlib compression library"
url=https://github.com/madler/zlib/releases/download/v1.3.1/zlib-1.3.1.tar.xz
build() {
    CHOST=$TARGET ./configure --prefix=/usr --shared
    make -j"$JOBS"; make DESTDIR="$DESTDIR" install
}
