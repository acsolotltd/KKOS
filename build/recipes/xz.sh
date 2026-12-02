name=xz version=5.8.1 deps="musl" desc="liblzma + xz tools"
url=https://github.com/tukaani-project/xz/releases/download/v5.8.1/xz-5.8.1.tar.xz
build() { autotools --disable-nls --disable-doc; }
