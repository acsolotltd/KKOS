# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfce4-panel version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui libxfce4windowing xfconf exo garcon cairo libX11" desc="Xfce panel"
url=https://archive.xfce.org/src/xfce/xfce4-panel/4.20/xfce4-panel-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-wayland
}
