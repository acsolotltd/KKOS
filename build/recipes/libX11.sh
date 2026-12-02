name=libX11 version=1.8.10 deps="musl libxcb xtrans xorgproto" desc="Xlib"
url=https://www.x.org/releases/individual/lib/libX11-1.8.10.tar.xz
build() { xorg_autotools --disable-loadable-i18n; }
