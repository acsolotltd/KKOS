name=glib version=2.82.2 deps="musl libffi pcre2 zlib" desc="GLib core library"
url=https://download.gnome.org/sources/glib/2.82/glib-2.82.2.tar.xz
build() {
    meson setup _b --cross-file "$(meson_cross_file)" --prefix=/usr --libdir=lib \
        -Db_asneeded=false -Dtests=false -Dnls=disabled -Dlibmount=disabled -Dselinux=disabled -Dglib_debug=disabled
    meson compile -C _b -j "$JOBS"
    DESTDIR="$DESTDIR" meson install -C _b
}
