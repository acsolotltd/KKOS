name=dejavu-fonts version=2.37 deps="" desc="DejaVu fonts (Sans, Sans Mono)"
url=https://github.com/dejavu-fonts/dejavu-fonts/releases/download/version_2_37/dejavu-fonts-ttf-2.37.tar.bz2
build() {
    for f in DejaVuSansMono DejaVuSansMono-Bold DejaVuSans DejaVuSans-Bold; do
        install -Dm644 "ttf/$f.ttf" "$DESTDIR/usr/share/fonts/TTF/$f.ttf"
    done
}
