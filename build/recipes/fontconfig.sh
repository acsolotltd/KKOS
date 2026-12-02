# NOTE: needs host gperf
name=fontconfig version=2.15.0 deps="musl expat freetype" desc="font configuration and lookup"
url=https://www.freedesktop.org/software/fontconfig/release/fontconfig-2.15.0.tar.xz
build() { autotools --disable-docs --disable-nls --disable-cache-build --with-default-fonts=/usr/share/fonts --with-cache-dir=/var/cache/fontconfig; }
