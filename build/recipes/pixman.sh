name=pixman version=0.43.4 deps="musl" desc="pixel manipulation library (software renderer)"
url=https://www.cairographics.org/releases/pixman-0.43.4.tar.gz
build() { meson_pkg -Dtests=disabled -Ddemos=disabled -Dgtk=disabled -Dlibpng=disabled; }
