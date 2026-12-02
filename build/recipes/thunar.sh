# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=thunar version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui xfconf exo garcon libpng" desc="Xfce file manager"
url=https://archive.xfce.org/src/xfce/thunar/4.20/thunar-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-gudev --disable-notifications --disable-exif --disable-pcre2
}
