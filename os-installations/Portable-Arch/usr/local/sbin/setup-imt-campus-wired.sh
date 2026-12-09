#!/bin/sh
# Create or update the wired profile for the classroom PCs of the IMT Nord
# Europe campus (Active Directory domain imtld.local), kept separate from the
# profile made by setup-imt-mde-wired.sh.
# There is no captive portal: the web is only reachable through the proxy
# given by the PAC file below, which the classroom PCs use. NetworkManager
# can't hand a proxy to applications, so each one gets it elsewhere:
#   Chromium-based browsers: /etc/{brave,chromium}/policies/managed/
#   LibreWolf (Flatpak): ~/.var/app/io.gitlab.librewolf-community/.librewolf/
#   VSCodium (Flatpak): run setup-codium-pac.sh as your user
#   shell: campus_proxy in ~/.config/bashrc.d/30-campus-proxy.bash
#   (10.100.1.4:8080 is the PAC's default; read the PAC again if it stops
#   working)
# Browsers fall back to direct connections when the PAC can't be loaded, so
# their setting can stay on other networks.
#
# Usage (as root): setup-imt-campus-wired.sh [PROFILE_NAME]
#
## https://wiki.archlinux.org/title/NetworkManager
## https://man.archlinux.org/man/nmcli.1
## https://man.archlinux.org/man/nm-settings-nmcli.5

set -eu

PROFILE=${1:-'Conexão com fio Campus IMT NE'}
PAC_URL='http://proxy.etu.imtld.local:1812/pac_files/sallesdouai.pac'

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

command -v nmcli >/dev/null || fail 'Missing command: nmcli'
nmcli general status >/dev/null || fail 'NetworkManager is not running.'

# Device: no interface name and no MAC to match, so the profile can be
# activated on the wired port of any campus PC.
#
# Link: same as setup-imt-mde-wired.sh (NetworkManager leaves autonegotiation
# to the adapter, so reapplying the profile doesn't drop the link).
#
# MAC: the PC's own (permanent) address, not the "stable" one from
# conf.d/anonymity.conf. The classroom ports are meant for these PCs and
# the DHCP server knows them by that address (it hands out the PC's own IP
# and host name), so a derived MAC risks getting no lease.
#
# DNS: only the servers announced by the network; the proxy resolves
# external names anyway. DNSSEC and DNS over TLS are off, as on the MDE
# profile (setup-imt-mde-wired.sh): IMT's servers don't support DNSSEC and,
# with no direct route to the internet, TLS on port 853 can't work, so the
# global "allow-downgrade" and "opportunistic" would only leave
# systemd-resolved cycling through failing feature levels.
#
# Autoconnect is off: the profile is chosen by hand on a campus PC.
set -- \
    connection.interface-name '' \
    802-3-ethernet.mac-address '' \
    802-3-ethernet.auto-negotiate no \
    802-3-ethernet.speed 0 \
    802-3-ethernet.duplex '' \
    802-3-ethernet.cloned-mac-address permanent \
    ipv4.method auto \
    ipv4.ignore-auto-dns no \
    ipv4.dns '' \
    ipv6.method auto \
    ipv6.ignore-auto-dns no \
    ipv6.dns '' \
    connection.dns-over-tls no \
    connection.dnssec no \
    connection.autoconnect no \
    connection.zone work

uuid="$(nmcli -g connection.uuid connection show id "${PROFILE}" \
    2>/dev/null)" || uuid=""
if [ -n "${uuid}" ]; then
    nmcli connection modify id "${PROFILE}" "$@"
    printf 'Updated the profile "%s".\n' "${PROFILE}"
else
    nmcli connection add type ethernet con-name "${PROFILE}" "$@"
    uuid="$(nmcli -g connection.uuid connection show id "${PROFILE}")"
    printf 'Created the profile "%s".\n' "${PROFILE}"
fi

printf 'UUID: %s\n' "${uuid}"
printf 'Proxy (set it in each application): %s\n' "${PAC_URL}"
printf 'If the profile is active, reconnect it to apply the changes.\n'
