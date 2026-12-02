name=xkeyboard-config version=2.43 deps="" desc="keyboard layout data"
url=https://www.x.org/releases/individual/data/xkeyboard-config/xkeyboard-config-2.43.tar.xz
build() { meson_pkg -Dnls=false -Dxorg-rules-symlinks=false; }
