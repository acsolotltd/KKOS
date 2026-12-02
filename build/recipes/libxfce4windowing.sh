# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=libxfce4windowing version=4.20.0 deps="musl gtk3 libX11 libXrandr" desc="Xfce windowing abstraction"
url=https://archive.xfce.org/src/xfce/libxfce4windowing/4.20/libxfce4windowing-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-wayland
}
