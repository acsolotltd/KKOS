.PHONY: verify version usb all check check-desktop test recipes toolchain server desktop run run-desktop boot-test boot-test-desktop \
        vm-install vm-boot vm-install-desktop vm-boot-desktop conflicts clean
all:             ; build/build-all.sh
version:         ; @cat VERSION
verify:          ; build/verify.sh
usb:             ; tests/write-usb.sh $(ISO) $(DEV)     # make usb ISO=work/KingKong-desktop.iso DEV=/dev/sdX
check:           verify ; build/check-host.sh
check-desktop:   verify ; build/check-host.sh desktop
test:            ; python3 tests/test_mo.py && python3 tests/test_installer.py && python3 tests/test_scripts.py
recipes:         ; build/check-recipes.sh kingkong-server kingkong-desktop
conflicts:       ; build/check-conflicts.sh
toolchain:       check ; build/toolchain.sh
server:          toolchain ; build/image.sh server
desktop:         check-desktop toolchain ; build/image.sh desktop
run:             ; qemu-system-x86_64 -m 2G $$([ -w /dev/kvm ] && echo -enable-kvm) -cdrom work/KingKong-server.iso -boot d -nic user
run-desktop:     ; qemu-system-x86_64 -m 3G $$([ -w /dev/kvm ] && echo -enable-kvm) -device virtio-vga -device qemu-xhci -device usb-kbd -device usb-tablet -cdrom work/KingKong-desktop.iso -boot d -nic user
boot-test:       ; tests/boot_test.sh work/KingKong-server.iso
boot-test-desktop: ; tests/boot_test.sh work/KingKong-desktop.iso desktop
vm-install:      ; tests/vm.sh install server
vm-boot:         ; tests/vm.sh boot server
vm-install-desktop: ; tests/vm.sh install desktop
vm-boot-desktop: ; tests/vm.sh boot desktop
clean:           ; rm -rf work/rootfs-* work/iso-* work/*.iso work/initramfs
