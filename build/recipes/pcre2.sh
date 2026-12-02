name=pcre2 version=10.44 deps="musl" desc="Perl-compatible regular expressions"
url=https://github.com/PCRE2Project/pcre2/releases/download/pcre2-10.44/pcre2-10.44.tar.bz2
build() { autotools --enable-pcre2-16 --enable-pcre2-32 --enable-jit; }
