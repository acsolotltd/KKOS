# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=libxfce4util version=4.20.0 deps="musl glib" desc="Xfce utility library"
url=https://archive.xfce.org/src/xfce/libxfce4util/4.20/libxfce4util-4.20.0.tar.bz2
build() {
    xfce_autotools
}
