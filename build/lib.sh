# Shared helpers for recipes. Sourced by mobuild.sh.
. "$(dirname "${BASH_SOURCE[0]}")/config.sh"
mkdir -p "$SRC" "$BUILD" "$SYSROOT" "$HOST" "$REPO"

# $HOST/bin goes LAST: the python3 we build there has no lzma; system python3 must win (mo needs lzma)
export HOST_PYTHON3="${HOST_PYTHON3:-$(command -v python3)}"   # system python, pinned by absolute path
export PATH="$TOOLCHAIN/bin:$PATH:$HOST/bin"
# detect the toolchain's target triple from whatever compiler is installed
TARGET=$( { ls "$TOOLCHAIN"/bin/*musl-gcc 2>/dev/null || true; } | head -1 | xargs -r basename 2>/dev/null | sed 's/-gcc$//' || true)
if [ -z "$TARGET" ] && [ "${NEED_TOOLCHAIN:-1}" = 1 ]; then
    echo "ERROR: no cross toolchain in $TOOLCHAIN. Run: build/toolchain.sh" >&2; exit 1
fi
export TARGET
export CC="$TARGET-gcc" CXX="$TARGET-g++" AR="$TARGET-ar" RANLIB="$TARGET-ranlib"
export STRIP="$TARGET-strip" LD="$TARGET-ld" NM="$TARGET-nm" READELF="$TARGET-readelf"
export CFLAGS="-Os -pipe -fPIC -I$SYSROOT/usr/include"
export CXXFLAGS="$CFLAGS"
export CPPFLAGS="-I$SYSROOT/usr/include"
export LDFLAGS="-L$SYSROOT/usr/lib -Wl,-rpath-link,$SYSROOT/usr/lib"
export PKG_CONFIG_SYSROOT_DIR="$SYSROOT"
export PKG_CONFIG_LIBDIR="$SYSROOT/usr/lib/pkgconfig:$SYSROOT/usr/share/pkgconfig"

log() { printf '\033[1;32m==>\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

fetch() {   # fetch URL [SHA256]  -> prints local path. Tries the URL, then the Buildroot mirror.
    local url=$1 sum=${2:-} base f u ok=0
    base=$(basename "$url"); f="$SRC/$base"
    if [ ! -s "$f" ]; then
        for u in "$url" "https://sources.buildroot.net/${name:-x}/$base" "https://sources.buildroot.net/${name:-x}3/$base"; do
            log "download $u"
            if curl -fL --retry 2 --connect-timeout 15 -o "$f.part" "$u"; then mv "$f.part" "$f"; ok=1; break; fi
            rm -f "$f.part"
        done
        [ $ok = 1 ] || die "could not download $base. Download it yourself from $url and save it as: $f   then re-run make."
    fi
    local got; got=$(sha256sum "$f" | cut -d' ' -f1)
    if [ -n "$sum" ]; then
        [ "$got" = "$sum" ] || die "checksum mismatch for $f (got $got)"
    else
        [ "$ALLOW_UNPINNED" = 1 ] || die "no sha256 pinned for $url"
        echo "$base $got" >> "$WORK/pins.txt"
        log "UNPINNED source, sha256=$got  (verify against upstream!)"
    fi
    echo "$f"
}

unpack() {  # unpack tarball -> sets srcdir
    rm -rf "$BUILD/$name"; mkdir -p "$BUILD/$name"
    tar -xf "$1" -C "$BUILD/$name" --strip-components=1
    srcdir="$BUILD/$name"
}

autotools() {   # autotools [configure args...]
    no_regen
    ./configure --host="$TARGET" --prefix=/usr --sysconfdir=/etc --localstatedir=/var \
        --disable-static --enable-shared "$@"
    make -j"$JOBS" "${NOREGEN[@]}"
    make DESTDIR="$DESTDIR" "${NOREGEN[@]}" install
}

# X.Org autotools package. --disable-malloc0returnsnull answers a configure test that cannot run
# when cross-compiling; CC_FOR_BUILD is the host compiler for helper tools built during the build.
xorg_autotools() {
    CC_FOR_BUILD=gcc CFLAGS_FOR_BUILD= CPPFLAGS_FOR_BUILD= LDFLAGS_FOR_BUILD= \
    autotools --disable-malloc0returnsnull --disable-specs --disable-docs --disable-devel-docs \
        --without-xmlto --without-fop --without-xsltproc --without-doxygen --without-asciidoc "$@"
}

# Xfce / GNOME-style autotools package
xfce_autotools() {
    autotools --disable-nls --disable-introspection --disable-vala --disable-gtk-doc --disable-debug "$@"
}

# Cross-compile + install a meson project:  meson_pkg [meson options...]
meson_pkg() {
    meson setup _b --cross-file "$(meson_cross_file)" --prefix=/usr --libdir=lib --buildtype=minsize "$@"
    meson compile -C _b -j "$JOBS"
    DESTDIR="$DESTDIR" meson install -C _b
}

# Runs a target (musl) executable on this glibc host through musl's own dynamic loader, so
# meson/cmake configure-time "does this run?" tests work while cross-compiling.
target_run_wrapper() {
    local w="$BUILD/run-target.sh"
    cat > "$w" <<WEOF
#!/bin/sh
exec "$($CC -print-file-name=libc.so)" --library-path "$SYSROOT/usr/lib:$($CC -print-file-name=libgcc_s.so.1 | xargs dirname)" "\$@"
WEOF
    chmod +x "$w"; echo "$w"
}

meson_cross_file() {
    cat > "$BUILD/meson-cross.txt" <<MEOF
[binaries]
c = '$TARGET-gcc'
cpp = '$TARGET-g++'
ar = '$TARGET-ar'
strip = '$TARGET-strip'
pkg-config = 'pkg-config'
exe_wrapper = '$(target_run_wrapper)'
[host_machine]
system = 'linux'
cpu_family = 'x86_64'
cpu = 'x86_64'
endian = 'little'
[properties]
# same CPU family as the host => meson assumes it can run target binaries directly and ignores
# exe_wrapper; musl binaries cannot start on a glibc host without our wrapper, so force it.
needs_exe_wrapper = true
[built-in options]
c_args = ['-Os','-I$SYSROOT/usr/include']
c_link_args = ['-L$SYSROOT/usr/lib']
MEOF
    echo "$BUILD/meson-cross.txt"
}

cmake_toolchain_file() {
    cat > "$BUILD/cmake-toolchain.cmake" <<CEOF
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR x86_64)
set(CMAKE_C_COMPILER $TARGET-gcc)
set(CMAKE_CXX_COMPILER $TARGET-g++)
set(CMAKE_FIND_ROOT_PATH $SYSROOT/usr $TOOLCHAIN/$TARGET)
set(CMAKE_CROSSCOMPILING_EMULATOR $(target_run_wrapper))
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
CEOF
    echo "$BUILD/cmake-toolchain.cmake"
}

# Package DESTDIR into $REPO/<name>-<version>-<rel>.mo
#  - copies the full tree (headers, .a, pkg-config) into $SYSROOT for later builds
#  - then prunes dev/doc files and strips binaries so the runtime package is small
# Our filesystem is merged-/usr: /bin /sbin /lib are symlinks into /usr. Packages that install
# into real /sbin, /usr/sbin, /bin or /lib would clash with those symlinks, so fold them into /usr.
merge_usr() {
    local d
    for d in bin sbin usr/sbin; do
        if [ -d "$DESTDIR/$d" ] && [ ! -L "$DESTDIR/$d" ]; then
            mkdir -p "$DESTDIR/usr/bin"; cp -a "$DESTDIR/$d"/. "$DESTDIR/usr/bin/"; rm -rf "${DESTDIR:?}/$d"
        fi
    done
    if [ -d "$DESTDIR/lib" ] && [ ! -L "$DESTDIR/lib" ]; then
        mkdir -p "$DESTDIR/usr/lib"; cp -a "$DESTDIR/lib"/. "$DESTDIR/usr/lib/"; rm -rf "${DESTDIR:?}/lib"
    fi
}

# Rules for the shared sysroot (applied after every package AND before every build, so the state of an old
# work/ folder cannot break a build):
#  * no libtool .la files: they hold absolute /usr/lib paths that do not exist on the build machine
#    ("'/usr/lib/libXau.la' is not a valid libtool archive")
#  * no musl libc.so / loader: build-machine helper programs link with -L$SYSROOT/usr/lib and would pick
#    MUSL's libc instead of this PC's glibc (the cross compiler finds its own libc in the toolchain)
sysroot_clean() {
    find "$SYSROOT" -name '*.la' -delete 2>/dev/null || true
    rm -f "$SYSROOT/usr/lib/libc.so" "$SYSROOT/usr/lib/ld-musl-x86_64.so.1"
}
export KK_VERSION="$(cat "$ROOT/VERSION" 2>/dev/null || echo unknown)"

mkpkg() {
    merge_usr
    cp -a "$DESTDIR"/. "$SYSROOT"/
    sysroot_clean
    rm -rf "$DESTDIR"/usr/{include,share/man,share/info,share/doc,share/gtk-doc,lib/cmake,lib/pkgconfig,share/pkgconfig,share/aclocal}
    find "$DESTDIR" \( -name '*.a' -o -name '*.la' \) -delete
    find "$DESTDIR" -type f \( -perm -u+x -o -name '*.so*' \) | while read -r f; do
        head -c4 "$f" 2>/dev/null | grep -q ELF && "$STRIP" --strip-unneeded "$f" 2>/dev/null || true
    done
    local args=()
    for d in $deps; do args+=(--dep "$d"); done
    for c in ${config:-}; do args+=(--config "$c"); done
    "$HOST_PYTHON3" "$ROOT/mo/mo.py" pack "$DESTDIR" --name "$name" --version "$version-$REL" \
        --desc "$desc" "${args[@]}" -o "$REPO/$name-$version-$REL.mo"
}

# Tarball extraction gives arbitrary mtimes, which makes `make` try to re-run aclocal/automake
# (often a version nobody has installed). Re-stamp generated files oldest -> newest instead.
no_regen() {
    find . -name aclocal.m4 -exec touch {} + 2>/dev/null; sleep 1
    find . \( -name configure -o -name Makefile.in -o -name config.h.in \) -exec touch {} + 2>/dev/null; sleep 1
}
NOREGEN=(ACLOCAL=: AUTOMAKE=: AUTOCONF=: AUTOHEADER=: MAKEINFO=:)
