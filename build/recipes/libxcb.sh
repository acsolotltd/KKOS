name=libxcb version=1.17.0 deps="musl libXau libXdmcp xcb-proto" desc="X protocol C binding"
url=https://www.x.org/releases/individual/lib/libxcb-1.17.0.tar.xz
build() {
    # xcb-proto's data lives in the sysroot, not at the /usr paths its .pc file reports
    local py; py=$(ls -d "$SYSROOT"/usr/lib/python3*/site-packages | head -n 1)
    PYTHONPATH="$py" XCBPROTO_XCBINCLUDEDIR="$SYSROOT/usr/share/xcb" XCBPROTO_PYTHONDIR="$py" \
        xorg_autotools
}
