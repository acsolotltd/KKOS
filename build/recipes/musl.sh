name=musl version=1.2.5 deps="" url="" desc="musl libc, libgcc_s and libstdc++ runtime"
build() {
    mkdir -p "$DESTDIR/usr/lib"
    local libc; libc=$($CC -print-file-name=libc.so)
    [ -f "$libc" ] || die "cannot find libc.so via $CC"
    cp -L "$libc" "$DESTDIR/usr/lib/libc.so"
    ln -s libc.so "$DESTDIR/usr/lib/ld-musl-x86_64.so.1"
    for l in libgcc_s.so.1 libstdc++.so.6; do
        f=$($CC -print-file-name=$l)
        [ -f "$f" ] || die "cannot find $l"
        cp -L "$f" "$DESTDIR/usr/lib/$l"
    done
}
