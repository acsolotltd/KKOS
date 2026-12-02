# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfdesktop version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui libxfce4windowing xfconf garcon exo libX11" desc="Xfce desktop manager (wallpaper, icons)"
url=https://archive.xfce.org/src/xfce/xfdesktop/4.20/xfdesktop-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-notifications
}
