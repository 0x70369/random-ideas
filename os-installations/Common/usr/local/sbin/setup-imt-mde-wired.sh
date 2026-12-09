#!/bin/sh
# Create or update the wired profile for the IMT Nord Europe network at the
# Maison des Élèves (MDE). The network has a captive portal: after
# connecting, open any plain IP address in a browser (e.g. http://1.1.1.1),
# wait for the redirect to the portal and log in with the IMT credentials.
#
# Usage (as root): setup-imt-mde-wired.sh [PROFILE_NAME]
#
## https://wiki.archlinux.org/title/NetworkManager
## https://man.archlinux.org/man/nmcli.1
## https://man.archlinux.org/man/nm-settings-nmcli.5

set -eu

PROFILE=${1:-'Conexão com fio MDE IMT NE'}

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

command -v nmcli >/dev/null || fail 'Missing command: nmcli'
nmcli general status >/dev/null || fail 'NetworkManager is not running.'

# Link: with auto-negotiate=yes, NetworkManager forces autonegotiation through
# ethtool on every activation and reapply. On the ASIX AX88179 USB adapter
# that restarts the negotiation and the link drops for about 3 s. Proton VPN
# reapplies the profile when it connects (it adds a route to the VPN server),
# so its 4 s reachability check always failed. With auto-negotiate=no and no
# speed/duplex, NetworkManager leaves the link alone and the adapter still
# negotiates by itself (1000 Mb/s full duplex here).
#
# MAC: captive portals tie the login to the MAC address, so it must not
# change between connections, but it doesn't have to be the adapter's real
# one. An empty value inherits "stable" from conf.d/anonymity.conf: a MAC
# derived from this profile and a machine key, fixed for IMT and different
# on every other network.
#
# DNS: only the servers announced by the network (DHCP and router
# advertisements); the portal is only reachable through them. No public
# resolver is added: since 24 November 2026 Quad9 refuses every query from
# France, and before that it never answered on IMT's network anyway.
# DNSSEC and DNS over TLS are off for this profile: IMT's servers don't
# support DNSSEC and port 853 is blocked, so "allow-downgrade" and
# "opportunistic" only made systemd-resolved cycle through failing feature
# levels until no name resolved (the "resolve call failed" episodes fixed
# by restarting NetworkManager). With the VPN up, its own DNS is used.
#
# Autoconnect is off: the profile is chosen by hand when at IMT.
set -- \
    802-3-ethernet.auto-negotiate no \
    802-3-ethernet.speed 0 \
    802-3-ethernet.duplex '' \
    802-3-ethernet.cloned-mac-address '' \
    ipv4.method auto \
    ipv4.ignore-auto-dns no \
    ipv4.dns '' \
    ipv4.dns-priority 0 \
    ipv6.method auto \
    ipv6.ignore-auto-dns no \
    ipv6.dns '' \
    ipv6.dns-priority 0 \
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
    nmcli connection add type ethernet ifname '*' con-name "${PROFILE}" "$@"
    uuid="$(nmcli -g connection.uuid connection show id "${PROFILE}")"
    printf 'Created the profile "%s".\n' "${PROFILE}"
fi

printf 'UUID: %s\n' "${uuid}"
printf 'Add this UUID to UPSTREAM_UUIDS in 90-hotspot to share this network.\n'
printf 'If the profile is active, reconnect it to apply the changes.\n'
