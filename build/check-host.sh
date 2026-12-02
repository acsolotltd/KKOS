#!/usr/bin/env bash
# Verifies the build host has everything needed, before you spend an hour finding out the hard way.
miss=()
need() { command -v "$1" >/dev/null 2>&1 || miss+=("$1"); }
for t in gcc g++ make curl tar xz bzip2 gzip patch perl bison flex m4 bc cpio file openssl \
         pkg-config ninja meson mksquashfs xorriso grub-mkrescue python3 mformat; do need "$t"; done
python3 -c 'import sys; assert sys.version_info >= (3,12)' 2>/dev/null || miss+=("python3>=3.12")
python3 -c 'import lzma, ssl, tomllib' 2>/dev/null || miss+=("python3 with lzma+ssl (apt: python3 liblzma-dev)")
[ -e /usr/include/libelf.h ] || miss+=("libelf-dev")
[ -e /usr/include/openssl/ssl.h ] || miss+=("libssl-dev")
ls /usr/lib/grub/i386-pc >/dev/null 2>&1 || miss+=("grub-pc-bin")
ls /usr/lib/grub/x86_64-efi >/dev/null 2>&1 || miss+=("grub-efi-amd64-bin")
if [ "${1:-}" = desktop ]; then
    for t in gperf bdftopcf mkfontscale mkfontdir xsltproc glib-compile-resources glib-compile-schemas gdbus-codegen glib-genmarshal glib-mkenums msgfmt update-mime-database; do need "$t"; done
    [ -e /usr/include/expat.h ] || miss+=("libexpat1-dev")
fi
free_gb=$(df -BG --output=avail . | tail -1 | tr -dc 0-9)
[ "${free_gb:-0}" -ge 15 ] || echo "WARNING: only ${free_gb}G free here; want >= 15G"
if [ ${#miss[@]} -eq 0 ]; then echo "host OK"; exit 0; fi
echo "Missing: ${miss[*]}"
echo
echo "Debian/Ubuntu/Kali one-liner:"
echo "  sudo apt install -y build-essential bison flex m4 bc cpio file curl xz-utils bzip2 patch perl \\"
echo "    pkg-config ninja-build meson python3 libelf-dev libssl-dev squashfs-tools xorriso mtools \\"
echo "    grub-pc-bin grub-efi-amd64-bin qemu-system-x86 openssl"
echo "  desktop edition also needs:"
echo "  sudo apt install -y gperf xfonts-utils xsltproc libglib2.0-bin libglib2.0-dev-bin gettext libexpat1-dev shared-mime-info libgtk-3-bin ovmf"
exit 1
