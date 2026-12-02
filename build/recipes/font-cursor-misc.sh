name=font-cursor-misc version=1.0.4 deps="font-util" desc="X core cursor font"
url=https://www.x.org/releases/individual/font/font-cursor-misc-1.0.4.tar.xz
build() { xorg_autotools --with-fontrootdir=/usr/share/fonts/X11; }
