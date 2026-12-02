name=xkbcomp version=1.4.7 deps="musl libX11 libxkbfile xkeyboard-config" desc="XKB keymap compiler (used by the X server)"
url=https://www.x.org/releases/individual/app/xkbcomp-1.4.7.tar.xz
build() { xorg_autotools; }
