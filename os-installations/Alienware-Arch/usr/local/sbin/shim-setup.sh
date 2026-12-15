#!/bin/sh
#
# shim-setup.sh install|remove
#
# Copies shim and MokManager next to systemd-boot in the ESP (/EFI/systemd),
# or removes them. shim loads "grubx64.efi" from its own folder, which is
# where systemd-boot-setup-shim.sh puts the MOK-signed systemd-boot.
## https://wiki.archlinux.org/title/Unified_Extensible_Firmware_Interface/Secure_Boot#shim

set -eu   # a failure shows up in pacman's output

src=/usr/share/shim-signed
dest=/boot/EFI/systemd

case "${1:-}" in
    install)
        mkdir -vp "${dest}"
        cp -vf "${src}/shimx64.efi" "${dest}/"
        cp -vf "${src}/mmx64.efi" "${dest}/"
        # shim is useless without the signed systemd-boot next to it
        /usr/local/sbin/systemd-boot-setup-shim.sh
        ;;
    remove)
        rm -vf "${dest}/shimx64.efi" "${dest}/mmx64.efi"
        ;;
    *)
        echo "Usage: $0 install|remove" >&2
        exit 2
        ;;
esac
sync
