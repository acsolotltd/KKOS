# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfwm4 version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui libxfce4windowing xfconf libX11 libXext libXrender libXcomposite libXdamage libXfixes libXrandr libXpresent libXres libXi" desc="Xfce window manager"
url=https://archive.xfce.org/src/xfce/xfwm4/4.20/xfwm4-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-epoxy --disable-startup-notification
}
