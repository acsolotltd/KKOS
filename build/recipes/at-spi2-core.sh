name=at-spi2-core version=2.54.0 deps="musl glib dbus" desc="accessibility toolkit (ATK + bridge), X11 support off"
url=https://download.gnome.org/sources/at-spi2-core/2.54/at-spi2-core-2.54.0.tar.xz
build() {
    meson_pkg -Dintrospection=disabled -Dx11=disabled
}
