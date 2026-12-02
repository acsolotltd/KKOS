# demos=true builds gtk3-widget-factory: a visual test you can run from the terminal
name=gtk3 version=3.24.43 deps="musl glib cairo pango gdk-pixbuf at-spi2-core libepoxy libX11 libXext libXi libXfixes libXrandr libXcursor libXinerama libXcomposite libXdamage libXrender fontconfig freetype shared-mime-info hicolor-icon-theme adwaita-icon-theme" desc="GTK 3 toolkit (X11 backend)"
url=https://download.gnome.org/sources/gtk+/3.24/gtk+-3.24.43.tar.xz
build() {
    meson_pkg -Dx11_backend=true -Dwayland_backend=false -Dbroadway_backend=false -Dintrospection=false \
        -Dtests=false -Dexamples=false -Ddemos=true -Dgtk_doc=false -Dman=false -Dcolord=no -Dcloudproviders=false -Dtracker3=false
}
