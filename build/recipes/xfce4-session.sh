# XFCE 4.20 series; if a configure option is rejected, the error names it: remove it
name=xfce4-session version=4.20.0 deps="musl gtk3 libxfce4util libxfce4ui libxfce4windowing xfconf libICE libSM iceauth libX11 dbus" desc="Xfce session manager (provides startxfce4)"
url=https://archive.xfce.org/src/xfce/xfce4-session/4.20/xfce4-session-4.20.0.tar.bz2
build() {
    xfce_autotools --disable-polkit --disable-legacy-sm
}
