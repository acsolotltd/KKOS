name=ca-certificates version=2026.1 deps="" url="" desc="Mozilla CA bundle (from curl.se)"
build() {
    local f; f=$(fetch https://curl.se/ca/cacert.pem "")
    install -Dm644 "$f" "$DESTDIR/etc/ssl/cert.pem"
    mkdir -p "$DESTDIR/etc/ssl/certs"; ln -s ../cert.pem "$DESTDIR/etc/ssl/certs/ca-certificates.crt"
}
