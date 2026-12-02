name=pango version=1.54.0 deps="musl glib harfbuzz fribidi cairo fontconfig freetype libXft libXrender" desc="text layout library"
url=https://download.gnome.org/sources/pango/1.54/pango-1.54.0.tar.xz
build() {
    meson_pkg -Dintrospection=disabled -Dfontconfig=enabled -Dcairo=enabled -Dxft=enabled -Dlibthai=disabled \
        -Dsysprof=disabled -Dbuild-testsuite=false -Dbuild-examples=false
}
