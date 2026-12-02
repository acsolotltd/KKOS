# Native Python used only to cross-compile the target Python (must be the same major.minor).
name=host-python version=3.15.0 native=1 deps="" desc="build-host python"
url=https://www.python.org/ftp/python/3.15.0/Python-3.15.0.tar.xz
build() {
    # Clean environment for ALL steps: none of the cross-compile settings (CC, CFLAGS, -L sysroot,
    # PKG_CONFIG_*) may leak in, or the host linker picks up musl libraries and fails.
    local clean=(env -i PATH=/usr/local/bin:/usr/bin:/bin HOME="$HOME" LANG=C)
    "${clean[@]}" ./configure --prefix="$HOST" --without-ensurepip
    "${clean[@]}" make -j"$JOBS"
    "${clean[@]}" make install
    [ -x "$HOST/bin/python3.15" ] || die "host python did not install to $HOST/bin/python3.15"
}
