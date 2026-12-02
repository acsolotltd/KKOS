name=st version=0.9.2 deps="musl libX11 libXft libXrender fontconfig freetype" desc="st: simple terminal for X"
url=https://dl.suckless.org/st/st-0.9.2.tar.gz
build() {
    cp config.def.h config.h
    sed -i 's/"st-256color"/"xterm-256color"/; s/Liberation Mono:pixelsize=12:antialias=true:autohint=true/DejaVu Sans Mono:pixelsize=16:antialias=true/' config.h
    make -j"$JOBS" PREFIX=/usr X11INC="$SYSROOT/usr/include" X11LIB="$SYSROOT/usr/lib" \
         PKG_CONFIG="pkg-config" CC="$CC"
    install -Dm755 st "$DESTDIR/usr/bin/st"       # (skip 'make install': it runs tic on the build host)
}
