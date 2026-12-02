# NOTE: needs host tools bdftopcf, mkfontscale, mkfontdir (apt: xfonts-utils)
name=font-misc-misc version=1.1.3 deps="font-util" desc="X core bitmap fonts: fixed"
url=https://www.x.org/releases/individual/font/font-misc-misc-1.1.3.tar.xz
build() { xorg_autotools --with-fontrootdir=/usr/share/fonts/X11; }
