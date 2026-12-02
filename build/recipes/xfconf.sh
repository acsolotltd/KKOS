# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfconf version=4.20.0 deps="musl glib libxfce4util dbus" desc="Xfce settings store"
url=https://archive.xfce.org/src/xfce/xfconf/4.20/xfconf-4.20.0.tar.bz2
build() {
    xfce_autotools
}
