# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=libxfce4ui version=4.20.0 deps="musl gtk3 libxfce4util xfconf libICE libSM libX11" desc="Xfce widgets library"
url=https://archive.xfce.org/src/xfce/libxfce4ui/4.20/libxfce4ui-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-startup-notification
}
