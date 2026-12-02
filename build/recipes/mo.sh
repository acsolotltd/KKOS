name=mo version=0.1.0 url="" deps="python xz" desc="the KingKong package manager"
build() {
    install -Dm755 "$ROOT/mo/mo.py" "$DESTDIR/usr/bin/mo"
    sed -i '1s|.*|#!/usr/bin/python3|' "$DESTDIR/usr/bin/mo"
}
