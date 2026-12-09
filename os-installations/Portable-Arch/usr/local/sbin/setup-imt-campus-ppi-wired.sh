#!/bin/sh
# Create or update the wired profile for the PPI classroom of the IMT Nord
# Europe campus. Unlike the other classrooms (setup-imt-campus-wired.sh),
# there is no DHCP here: each PC has its own static address, shown in
# Windows under the Ethernet adapter's IPv4 properties. Use the address of
# the PC the portable system is running on, and only there: on another PC
# it would clash with the PC that owns it.
# As in the other classrooms, the web is only reachable through the campus
# proxy: the PAC and campus_proxy (~/.config/bashrc.d/30-campus-proxy.bash)
# cover this profile too.
#
# Usage (as root): setup-imt-campus-ppi-wired.sh IPV4_ADDRESS [PROFILE_NAME]
#   e.g. setup-imt-campus-ppi-wired.sh 10.2.29.218
#
## https://wiki.archlinux.org/title/NetworkManager
## https://man.archlinux.org/man/nmcli.1
## https://man.archlinux.org/man/nm-settings-nmcli.5

set -eu

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

[ "$#" -ge 1 ] || fail "Usage: ${0##*/} IPV4_ADDRESS [NAME]"
ADDRESS=$1
PROFILE=${2:-'Conexão com fio Campus IMT NE PPI'}

# The classroom's network, as set on its PCs
PREFIX=16
GATEWAY='10.2.1.1'
DNS='10.12.130.1,10.12.130.2'
DOMAIN='imtld.local'

OCTET='(25[0-5]|2[0-4][0-9]|1?[0-9]?[0-9])'
printf '%s\n' "${ADDRESS}" | grep -Eqx "10\\.2\\.${OCTET}\\.${OCTET}" ||
    fail "Not an address of the PPI network (10.2.0.0/${PREFIX}): ${ADDRESS}"

command -v nmcli >/dev/null || fail 'Missing command: nmcli'
nmcli general status >/dev/null || fail 'NetworkManager is not running.'

# Device, link and MAC: same as setup-imt-campus-wired.sh (no interface or
# MAC to match, autonegotiation left to the adapter, the PC's own MAC).
#
# IPv4: the PC's static address, gateway and DNS servers; there is no DHCP
# server to announce them. IPv6 isn't configured on this network, and
# "auto" may fail without blocking the connection.
#
# DNSSEC and DNS over TLS: off, for the same reasons as on the campus
# profile (setup-imt-campus-wired.sh).
#
# Autoconnect is off: the profile is chosen by hand on a PPI PC.
set -- \
    connection.interface-name '' \
    802-3-ethernet.mac-address '' \
    802-3-ethernet.auto-negotiate no \
    802-3-ethernet.speed 0 \
    802-3-ethernet.duplex '' \
    802-3-ethernet.cloned-mac-address permanent \
    ipv4.method manual \
    ipv4.addresses "${ADDRESS}/${PREFIX}" \
    ipv4.gateway "${GATEWAY}" \
    ipv4.dns "${DNS}" \
    ipv4.dns-search "${DOMAIN}" \
    ipv6.method auto \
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
printf 'Address: %s/%s\n' "${ADDRESS}" "${PREFIX}"
printf 'If the profile is active, reconnect it to apply the changes.\n'
