name=gdk-pixbuf version=2.42.12 deps="musl glib libpng" desc="image loading library (PNG built in)"
url=https://download.gnome.org/sources/gdk-pixbuf/2.42/gdk-pixbuf-2.42.12.tar.xz
build() {
    meson_pkg -Dpng=enabled -Djpeg=disabled -Dtiff=disabled -Dothers=disabled -Dbuiltin_loaders=png \
        -Dintrospection=disabled -Dman=false -Dgio_sniffing=false -Dinstalled_tests=false
}
