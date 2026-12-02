name=libXcomposite version=0.4.6 deps="musl libX11 libXfixes" desc="X Composite extension library"
url=https://www.x.org/releases/individual/lib/libXcomposite-0.4.6.tar.xz
build() {
    xorg_autotools
}
