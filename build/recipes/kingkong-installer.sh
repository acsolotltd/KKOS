name=kingkong-installer version=0.1 url="" deps="python e2fsprogs busybox openssl"
desc="kk-install: install KingKong to disk (UEFI/GPT)"
build() {
    install -Dm755 "$ROOT/installer/kk-install" "$DESTDIR/usr/bin/kk-install"
}
