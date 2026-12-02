name=fribidi version=1.0.15 deps="musl" desc="Unicode bidi library"
url=https://github.com/fribidi/fribidi/releases/download/v1.0.15/fribidi-1.0.15.tar.xz
build() {
    meson_pkg -Ddocs=false -Dtests=false
}
