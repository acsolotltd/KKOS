name=xf86-input-libinput version=1.5.0 deps="musl xorg-server libinput" desc="X input driver using libinput"
url=https://www.x.org/releases/individual/driver/xf86-input-libinput-1.5.0.tar.xz
build() { xorg_autotools; }
