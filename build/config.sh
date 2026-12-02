# KingKong build configuration (sourced by every build script)
export ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export WORK="${WORK:-$ROOT/work}"
export SRC="$WORK/src" BUILD="$WORK/build" SYSROOT="$WORK/sysroot"
export TOOLCHAIN="$WORK/toolchain" HOST="$WORK/host" REPO="$WORK/repo"
export JOBS="${JOBS:-$(nproc)}"
export REL=1

# Compiler: a PREBUILT musl cross-compiler (we do not rebuild gcc; that was the fragile part).
# Everything that ends up in the image is still compiled from source by our recipes.
# Option A (default): musl.cc.  Option B: Bootlin.  Option C: download it yourself and set
#   TOOLCHAIN_TARBALL=/path/to/file.tar.{gz,xz}
export TOOLCHAIN_URLS="${TOOLCHAIN_URLS:-https://musl.cc/x86_64-linux-musl-cross.tgz https://toolchains.bootlin.com/downloads/releases/toolchains/x86-64/tarballs/x86-64--musl--stable-2024.05-1.tar.xz}"
export TOOLCHAIN_TARBALL="${TOOLCHAIN_TARBALL:-}"

# 1 = allow sources with no pinned sha256 (hash printed + saved to work/pins.txt)
export ALLOW_UNPINNED="${ALLOW_UNPINNED:-1}"
# Image size budget in MB (build fails if exceeded)
export MAX_SIZE_MB="${MAX_SIZE_MB:-2000}"

# Desktop stage: x1 = Xorg + terminal, x2 = + GTK3, xfce = + XFCE (default). e.g.  DESKTOP_STAGE=x1 make desktop
export DESKTOP_STAGE="${DESKTOP_STAGE:-xfce}"
