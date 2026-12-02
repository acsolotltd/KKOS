name=nmap version=7.95 deps="musl openssl libpcap zlib" desc="network scanner (nmap + nping + ncat)"
url=https://nmap.org/dist/nmap-7.95.tar.bz2
build() {
    no_regen     # bundled libpcre/libdnet/liblua would otherwise try to re-run aclocal-1.16
    # nmap may build its own (older) bundled libpcap; if our global "-I$SYSROOT/usr/include" is on the
    # command line, that old libpcap compiles against our NEWER pcap headers and fails (DLT_MATCHING_MAX).
    # So: no global include path. OpenSSL and zlib are found through their explicit --with-* options.
    local clean=(env CPPFLAGS= CFLAGS="-Os -pipe" CXXFLAGS="-Os -pipe" LDFLAGS="-Wl,-rpath-link,$SYSROOT/usr/lib")
    "${clean[@]}" ./configure --host="$TARGET" --prefix=/usr --without-zenmap --without-ndiff \
        --with-libpcap="$SYSROOT/usr" --with-openssl="$SYSROOT/usr" \
        --with-libpcre=included --with-liblua=included --with-libz="$SYSROOT/usr" \
        --without-libssh2 --disable-nls
    "${clean[@]}" make "${NOREGEN[@]}"        # serial on purpose: nmap's top-level Makefile has parallel-build races
    "${clean[@]}" make DESTDIR="$DESTDIR" "${NOREGEN[@]}" install
}
