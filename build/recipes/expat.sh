name=expat version=2.6.4 deps="musl" desc="XML parser"
url=https://github.com/libexpat/libexpat/releases/download/R_2_6_4/expat-2.6.4.tar.xz
build() { autotools --without-docbook --without-examples --without-tests --without-xmlwf; }
