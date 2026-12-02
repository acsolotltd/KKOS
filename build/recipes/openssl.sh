name=openssl version=3.4.0 deps="musl zlib" desc="OpenSSL libraries and the openssl CLI"
url=https://github.com/openssl/openssl/releases/download/openssl-3.4.0/openssl-3.4.0.tar.gz
build() {
    # OpenSSL prepends --cross-compile-prefix to CC/AR itself, so our CC/AR/... must NOT be set
    # (otherwise the prefix is applied twice: x86_64-linux-musl-x86_64-linux-musl-gcc).
    local ev=(env -u CC -u CXX -u AR -u RANLIB -u STRIP -u LD -u NM -u READELF)
    "${ev[@]}" ./Configure linux-x86_64 --prefix=/usr --openssldir=/etc/ssl --libdir=lib \
        --cross-compile-prefix="$TARGET-" shared no-tests no-docs zlib
    "${ev[@]}" make -j"$JOBS"
    "${ev[@]}" make DESTDIR="$DESTDIR" install_sw install_ssldirs
}
