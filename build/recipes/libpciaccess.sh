name=libpciaccess version=0.18.1 deps="musl zlib" desc="PCI access library"
url=https://www.x.org/releases/individual/lib/libpciaccess-0.18.1.tar.xz
build() { meson_pkg; }
