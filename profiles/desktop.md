# Desktop edition: Xorg + XFCE

Built in three stages. Each stage reuses everything already built, ends in something you can boot and
test, and is selected with `DESKTOP_STAGE`:

| Stage | Command | You get | Packages |
|---|---|---|---|
| X1 | `DESKTOP_STAGE=x1 make desktop` | Xorg + libinput + `st` terminal | 50 |
| X2 | `DESKTOP_STAGE=x2 make desktop` | + GTK3 (run `gtk3-widget-factory` from the terminal) | 75 |
| X3 | `make desktop` (default) | + XFCE 4.20: panel, xfwm4, xfdesktop, Thunar, settings, session | 93 |

## Steps
1. Host tools: `make check-desktop` prints the apt line.
2. `make test && make recipes` (expect OK, OK, recipes OK).
3. `DESKTOP_STAGE=x1 make desktop 2>&1 | tee build.log`, then `make boot-test-desktop` and `make run-desktop`.
4. `DESKTOP_STAGE=x2 make desktop ...`, boot it, open a terminal, run `gtk3-widget-factory`.
5. `make desktop ...` (XFCE). `kk-session` starts `startxfce4` automatically once it is installed.
6. Install: `make vm-install-desktop`, run `kk-install`, power off, `make vm-boot-desktop`.

## How it fits together
- Live ISO: tty1 auto-starts `kk-session` (Xorg, then `startxfce4`, or `st` if XFCE is not installed).
- Installed system: normal password login on tty1, then the desktop starts (`/etc/profile.d/kk-desktop.sh`).
- Ctrl+Alt+F2 is always a text console (recovery). Logs: `/run/xorg.log`, `/run/session.log`.
- GTK/mime/icon caches are compiled on the build host by `build/image.sh`.
- Software rendering only (no Mesa/GL): X's modesetting driver + XFCE's non-GL compositor.

## Known gaps
No browser, no sound, no network manager (DHCP on boot), runs as root (live and installed).
Versions/URLs/configure options of X2/X3 packages are written from memory and unverified: a 404 or a
rejected `--option` is expected occasionally; the error names the problem.
Size estimate: X1 +120 MB, X2 +200 MB, X3 +300-400 MB; total well under 2 GB.
