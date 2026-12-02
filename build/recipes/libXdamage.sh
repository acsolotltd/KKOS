name=libXdamage version=1.1.6 deps="musl libX11 libXfixes" desc="X Damage extension library"
url=https://www.x.org/releases/individual/lib/libXdamage-1.1.6.tar.xz
build() {
    xorg_autotools
}
