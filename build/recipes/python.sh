name=python version=3.15.0 deps="musl zlib openssl libffi xz" builddeps="host-python"
desc="Python 3.15 interpreter and standard library"
url=https://www.python.org/ftp/python/3.15.0/Python-3.15.0.tar.xz
build() {
    # answers for run-time tests configure cannot perform when cross-compiling
    ac_cv_file__dev_ptmx=yes ac_cv_file__dev_ptc=no ac_cv_buggy_getaddrinfo=no ./configure \
        --host="$TARGET" --build="$(./config.guess)" --prefix=/usr \
        --with-build-python="$HOST/bin/python3.15" --with-openssl="$SYSROOT/usr" \
        --enable-shared --without-ensurepip --disable-test-modules \
        --without-doc-strings --with-lto=no
    make -j"$JOBS"; make DESTDIR="$DESTDIR" install
    for m in _lzma _ssl _ctypes zlib; do   # mo needs lzma (reads .mo) and ssl (https)
        find "$DESTDIR/usr/lib/python3.15" -name "${m}*.so" | grep -q . || die "python built WITHOUT $m"
    done
    ln -sf python3.15 "$DESTDIR/usr/bin/python3"; ln -sf python3 "$DESTDIR/usr/bin/python"
    local lib="$DESTDIR/usr/lib/python3.15"
    rm -rf "$lib"/{idlelib,tkinter,turtledemo,turtle.py,test,lib2to3} "$lib"/config-*
    find "$DESTDIR" -name __pycache__ -prune -exec rm -rf {} +
}
