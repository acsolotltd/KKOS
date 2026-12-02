name=libdrm version=2.4.124 deps="musl" desc="DRM userspace library"
url=https://dri.freedesktop.org/libdrm/libdrm-2.4.124.tar.xz
build() {
    meson_pkg -Dintel=disabled -Dradeon=disabled -Damdgpu=disabled -Dnouveau=disabled -Dvmwgfx=disabled \
        -Dfreedreno=disabled -Dvc4=disabled -Detnaviv=disabled -Dtests=false -Dman-pages=disabled \
        -Dvalgrind=disabled -Dcairo-tests=disabled
}
