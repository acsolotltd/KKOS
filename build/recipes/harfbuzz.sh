name=harfbuzz version=10.1.0 deps="musl glib freetype" desc="text shaping library"
url=https://github.com/harfbuzz/harfbuzz/releases/download/10.1.0/harfbuzz-10.1.0.tar.xz
build() {
    meson_pkg -Dtests=disabled -Ddocs=disabled -Dbenchmark=disabled -Dutilities=disabled -Dglib=enabled \
        -Dfreetype=enabled -Dcairo=disabled -Dicu=disabled -Dgobject=disabled -Dintrospection=disabled
}
