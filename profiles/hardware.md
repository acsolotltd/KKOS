# Running KingKong on real hardware

## Before you boot
1. **BIOS/UEFI settings:** Secure Boot **off** (the kernel and GRUB are unsigned). Boot mode **UEFI**.
   Storage mode **AHCI** (Intel "RST/RAID" mode hides the disk; the kernel has the VMD driver but AHCI is safest).
2. **Write the stick:** `make usb ISO=work/KingKong-desktop.iso DEV=/dev/sdX` (refuses non-USB disks, mounted
   disks, the running system's disk; verifies afterwards). Find `sdX` with `lsblk`.
3. Boot menu key (F9 / F12 / Esc on most machines): pick the USB stick's **UEFI** entry.

## GRUB menu entries
| Entry | Use it when |
|---|---|
| KingKong | normal |
| verbose | boot hangs or goes blank: shows every kernel message |
| compatibility | hangs on a new machine: IOMMU off, no USB/NVMe power saving |
| debug | "boot medium not found": stops in a shell before searching, to look around |

## What the screen tells you
| You see | Meaning / next step |
|---|---|
| nothing after GRUB | pick *verbose*; if still blank, the machine does not hand over an EFI framebuffer: report the model |
| `Looking for the boot medium...` dots for 45 s, then a rescue shell | the USB stick or its controller is not seen: try another port (USB-A, not a hub), the *compatibility* entry; the shell prints `/proc/partitions` and `dmesg` |
| `no display device` (desktop) | not booted in UEFI mode (legacy/CSM): switch to UEFI |
| desktop but no keyboard/touchpad | send `dmesg | grep -i -E 'i2c|hid|pinctrl'` and the machine model |

## What works / does not (v1)
Works: UEFI boot from USB and NVMe/SATA, USB keyboards/mice, laptop keyboards, most touchpads (PS/2 and I2C),
wired Ethernet (Intel 1G/2.5G, Realtek, Broadcom), USB Ethernet and phone tethering (USB cable), the screen at the
firmware's native resolution (no GPU acceleration: Xorg uses software rendering on the UEFI framebuffer).
Does **not** work yet: Wi-Fi, Bluetooth, sound, GPU acceleration, suspend/resume, fingerprint/IR cameras,
Secure Boot, Thunderbolt docks with display-only devices. Wi-Fi needs firmware blobs + wpa_supplicant (planned).

## Report a problem
Boot the *verbose* entry, and if it reaches a shell or desktop: `dmesg > /tmp/d.txt; lspci; lsusb`.
Otherwise a photo of the last screen + the machine model is enough.
