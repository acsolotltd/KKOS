name=xorgproto version=2024.1 deps="" desc="X11 protocol headers (build-time)"
url=https://www.x.org/releases/individual/proto/xorgproto-2024.1.tar.xz
build() { meson_pkg -Dlegacy=false; }
