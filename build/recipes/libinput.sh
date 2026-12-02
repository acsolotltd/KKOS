name=libinput version=1.26.2 deps="musl eudev libevdev mtdev" desc="input device handling"
url=https://gitlab.freedesktop.org/libinput/libinput/-/archive/1.26.2/libinput-1.26.2.tar.gz
build() { meson_pkg -Dlibwacom=false -Ddebug-gui=false -Dtests=false -Ddocumentation=false -Dinstall-tests=false; }
