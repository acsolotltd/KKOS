name=libevdev version=1.13.3 deps="musl" desc="evdev input library"
url=https://www.freedesktop.org/software/libevdev/libevdev-1.13.3.tar.xz
build() { meson_pkg -Dtests=disabled -Ddocumentation=disabled; }
