# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfce4-settings version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui libxfce4windowing xfconf exo garcon libXi libXcursor libXrandr libX11" desc="Xfce settings manager and daemon"
url=https://archive.xfce.org/src/xfce/xfce4-settings/4.20/xfce4-settings-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-xorg-libinput --disable-libnotify --disable-upower-glib --disable-libxklavier --disable-sound-settings --disable-colord --disable-pluggable-dialogs
}
