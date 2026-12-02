name=kingkong-desktop-base version=1.0 url="" desc="desktop session scripts, device services, Xorg + terminal"
deps="kingkong-base xorg-server xf86-input-libinput xkbcomp st eudev fontconfig dejavu-fonts xkeyboard-config font-misc-misc font-cursor-misc"
build() {
    cp -a "$ROOT/overlay-desktop/." "$DESTDIR/"
    chmod 755 "$DESTDIR"/usr/bin/kk-* "$DESTDIR"/etc/init.d/rc.desktop
}
