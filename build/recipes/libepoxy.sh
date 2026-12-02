name=libepoxy version=1.5.10 deps="musl" desc="OpenGL dispatch library (no GL needed at build)"
url=https://github.com/anholt/libepoxy/releases/download/1.5.10/libepoxy-1.5.10.tar.xz
build() {
    meson_pkg -Degl=no -Dglx=no -Dx11=false -Dtests=false
}
