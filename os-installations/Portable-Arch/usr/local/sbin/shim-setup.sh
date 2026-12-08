#!/bin/sh
#
# shim-setup.sh install|remove
#
# Portable system: puts shim at the default boot path (/EFI/BOOT/BOOTX64.EFI),
# with MokManager next to it, so no computer needs a boot entry in its NVRAM.
# shim loads "grubx64.efi" from its own folder, which is where
# systemd-boot-setup-shim.sh puts the MOK-signed systemd-boot. bootctl update
# then skips BOOTX64.EFI, since it's owned by another boot loader.
## https://wiki.archlinux.org/title/Unified_Extensible_Firmware_Interface/Secure_Boot#shim

set -eu   # a failure shows up in pacman's output

src=/usr/share/shim-signed
dest=/boot/EFI/BOOT

case "${1:-}" in
    install)
        mkdir -vp "${dest}"
        cp -fv "${src}/shimx64.efi" "${dest}/BOOTX64.EFI"
        cp -fv "${src}/mmx64.efi" "${dest}/mmx64.efi"
        # fwupd requires shim in EFI/systemd
        mkdir -vp "/boot/EFI/systemd"
        cp -fv "${src}/shimx64.efi" "/boot/EFI/systemd/"
        # shim is useless without the signed systemd-boot next to it
        /usr/local/sbin/systemd-boot-setup-shim.sh
        ;;
    remove)
        # Hand the default boot path back to systemd-boot
        cp -fv "/boot/EFI/systemd/systemd-bootx64.efi" "${dest}/BOOTX64.EFI"
        rm -fv "${dest}/mmx64.efi"
        ;;
    *)
        echo "Usage: $0 install|remove" >&2
        exit 2
        ;;
esac
sync
