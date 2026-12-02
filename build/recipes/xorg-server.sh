# Software/modesetting only: no glamor/Mesa. The modesetting driver is built in.
name=xorg-server version=21.1.15 desc="the X server (Xorg)"
deps="musl xorgproto xtrans libXau libXdmcp libXfont2 libxkbfile libpciaccess libxcvt libdrm pixman eudev openssl xkbcomp xkeyboard-config font-misc-misc font-cursor-misc"
url=https://www.x.org/releases/individual/xserver/xorg-server-21.1.15.tar.xz
build() {
    meson_pkg -Dxorg=true -Dglamor=false -Dxephyr=false -Dxnest=false -Dxvfb=false -Dxwayland=false \
        -Dudev=true -Dsystemd_logind=false -Dsecure-rpc=false -Ddri3=false -Dxkb_output_dir=/var/lib/xkb \
        -Dxkb_dir=/usr/share/X11/xkb -Ddefault_font_path=/usr/share/fonts/X11/misc,/usr/share/fonts/TTF
}
