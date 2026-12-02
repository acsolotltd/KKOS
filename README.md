# KingKong

A from-scratch Linux distribution for security work (Kali-style), with its own Python package
manager, **`mo`**. No distro base: kernel, libc, userland, Python, and nmap are all
compiled from upstream source by this repo's recipes, and the root filesystem is literally
`mo install kingkong-server` into an empty directory.

Server: Linux 6.12, musl, BusyBox (static), Python 3.15, nmap, mo.
Expected size: ISO ~150-250 MB, installed ~400 MB. `build/image.sh` fails the build above 2000 MB.
Desktop edition: Xorg + XFCE, built in stages (`profiles/desktop.md`); stage X1 (Xorg + terminal) is written.

## The whole thing in one command

```
make all                   # host check -> tests -> toolchain -> server ISO -> desktop x1 -> x2 -> XFCE (+ boot tests)
build/build-all.sh --dry-run          # show the plan
SKIP_DESKTOP=1 make all               # server only          STAGES="x1" make all       # only some desktop stages
```
Resumable: finished packages are cached in `work/repo`, so after a failure just run it again.
Every package logs to `work/logs/<pkg>.log`; on failure the **first real error** is printed with the log path,
and a failed parallel build is retried once serially (clears build races). Paste that block when asking for help.

## Is my folder up to date?
`make version` prints the release; `make verify` compares every file with the release checksums (`MANIFEST.sha256`)
and names files that differ, are missing, or are left over from older versions. It also runs at the start of
`make check`, `make server`, `make desktop` and `make all` (set `SKIP_VERIFY=1` if you edited files on purpose).

## Quick start (Debian/Ubuntu/Kali host, ~15 GB free, 1-2 hours first time)

```
make check               # tells you exactly which host packages are missing (+ apt one-liner)
make test                # mo unit tests
make server              # toolchain -> packages -> work/KingKong-server.iso
make boot-test           # boots the ISO headless in QEMU, expects a login prompt + logo
make run                 # boots it interactively   (login: root / kingkong)
```

### Toolchain
`build/toolchain.sh` installs a **prebuilt** musl cross-compiler (default: musl.cc, fallback: Bootlin).
It does not rebuild gcc (that was the fragile step). If downloads fail, fetch
`x86_64-linux-musl-cross.tgz` yourself into `work/src/` or run
`TOOLCHAIN_TARBALL=/path/file.tgz build/toolchain.sh`. Print its hash and check it against the source.

## Status: what is verified

Verified (automated): `mo` (5 tests), toolchain installer logic, recipe -> .mo -> index -> install
pipeline, overlay/logo placement, host check.
**Not run on a real build machine yet:** the compiling recipes, kernel config, initramfs, GRUB ISO.
Expect to adjust versions/flags on the first run. Riskiest: Python, then nmap.
`make boot-test` is the acceptance test.

## Layout
```
build/toolchain.sh  prebuilt cross compiler      build/recipes/*.sh  one recipe per package
build/mobuild.sh    recipes -> work/repo/*.mo    build/image.sh      mo install -> squashfs -> ISO
build/check-host.sh host dependency check        build/kernel.fragment, initramfs-init
overlay/            /etc defaults, logo, DHCP script      mo/mo.py   the package manager
```

## mo
```
mo update | install <pkg> | remove <pkg> [--autoremove] | upgrade | search <t> | list | info | files | owns
mo pack DIR --name N --version V --dep D -o N.mo   |   mo repo-index DIR
```
Gaps: no signed indexes (sha256 over HTTPS only), no rollback during extraction, no version
constraints on deps.

## Not done
Desktop recipes, disk installer, sshd, a real package mirror, signed repos. Default login is root;
change the password on first boot. Kernel has no modules, so exotic hardware may lack drivers (VMs and
common Intel/Realtek NICs + USB boot are covered).

## Installing to disk (kk-install)

Boot the live ISO **in UEFI mode, Secure Boot off**, log in as root and run `kk-install`.
It lists disks (never offers the USB/CD you booted from, mounted disks, or disks < 2 GiB), shows the plan,
makes you type the disk name to confirm, then: GPT (512 MiB FAT32 ESP + ext4 root labelled
`kingkong-root`), copies the system, sets hostname/root password, and writes the kernel as
`EFI/BOOT/BOOTX64.EFI`. The kernel has a built-in command line (`root=PARTLABEL=kingkong-root`), so no GRUB
and no initramfs are used on the installed system.

```
kk-install --dry-run --disk /dev/sda          # show the plan only
kk-install --disk /dev/sda --hostname kk --password-stdin --yes   # unattended
```
Try it safely in QEMU first: `make vm-install` (live ISO + blank 8 GB disk, UEFI; needs `sudo apt install ovmf`),
install, power off, then `make vm-boot` to boot the installed disk.

Limits (v1): UEFI only (legacy BIOS machines are refused), whole-disk install only (no dual boot),
no disk encryption, kernel updates need a manual copy to the ESP.

## Desktop (Xorg + XFCE), in stages
`make check-desktop`, then `DESKTOP_STAGE=x1 make desktop` (Xorg + terminal), `DESKTOP_STAGE=x2 make desktop` (+ GTK3),
`make desktop` (+ XFCE). Test with `make boot-test-desktop`, `make run-desktop`, `make vm-install-desktop`.
Details and layout: `profiles/desktop.md`. Live ISO logs straight into the desktop; an installed system asks
for the password on tty1 first.

## Real hardware
`make usb ISO=work/KingKong-desktop.iso DEV=/dev/sdX` writes and verifies a USB stick (with safety checks).
BIOS settings, boot menu entries, what each failure looks like, and what is/isn't supported: `profiles/hardware.md`.
