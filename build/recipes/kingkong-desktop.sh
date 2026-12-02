# Stage selector (DESKTOP_STAGE): x1 = Xorg + terminal | x2 = + GTK3 | xfce = + XFCE (default)
name=kingkong-desktop version=1.0 url="" desc="KingKong desktop edition (meta package)"
case "${DESKTOP_STAGE:-xfce}" in
    x1) extra="" ;;
    x2) extra="kingkong-gtk3" ;;
    *)  extra="kingkong-xfce" ;;
esac
deps="kingkong-server kingkong-desktop-base $extra"
build() { :; }
