name=cairo version=1.18.2 deps="musl pixman freetype fontconfig libpng zlib glib libX11 libXext libXrender" desc="2D graphics library"
url=https://cairographics.org/releases/cairo-1.18.2.tar.xz
build() {
    meson_pkg -Dxlib=enabled -Dxcb=disabled -Dxlib-xcb=disabled -Dfontconfig=enabled -Dfreetype=enabled \
        -Dpng=enabled -Dzlib=enabled -Dglib=enabled -Dtests=disabled -Dgtk2-utils=disabled -Dspectre=disabled -Dquartz=disabled
}
