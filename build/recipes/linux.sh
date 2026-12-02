name=linux version=6.18.44 deps="" desc="Linux kernel (everything built in, no modules)"
url=https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-6.18.44.tar.xz
build() {
    # Kernel is freestanding: build it with the host gcc (needs libelf-dev, libssl-dev, bc, flex, bison).
    local mk=(env -u CC -u CXX -u AR -u LD -u STRIP -u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS \
              -u PKG_CONFIG_LIBDIR -u PKG_CONFIG_SYSROOT_DIR make -j"$JOBS" ARCH=x86_64 \
              CC="gcc -std=gnu11" HOSTCC="gcc -std=gnu11")   # gcc 15 defaults to C23, which breaks 6.12
    "${mk[@]}" x86_64_defconfig
    scripts/kconfig/merge_config.sh -m .config "$ROOT/build/kernel.fragment"
    "${mk[@]}" olddefconfig
    "${mk[@]}" KCFLAGS="-Wno-error -Wno-unterminated-string-initialization" bzImage
    install -Dm644 arch/x86/boot/bzImage "$DESTDIR/boot/vmlinuz"
}
