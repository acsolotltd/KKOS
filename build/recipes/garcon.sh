# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=garcon version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui" desc="Xfce menu library"
url=https://archive.xfce.org/src/xfce/garcon/4.20/garcon-4.20.0.tar.bz2
build() {
    xfce_autotools
}
