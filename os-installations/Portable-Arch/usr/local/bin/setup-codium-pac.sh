#!/bin/sh
# Make the VSCodium Flatpak use the PAC file of the IMT Nord Europe campus
# proxy (see setup-imt-campus-wired.sh). Flatpak can't add command-line flags
# to an app, so this copies the launcher Flatpak exports to
# ~/.local/share/applications, which takes precedence, and adds
# --proxy-pac-url to its Exec lines. Elsewhere the PAC can't be loaded and
# VSCodium connects directly. Run it again if Flathub changes the launcher.
## https://code.visualstudio.com/docs/setup/network
#
# Usage (as your user): setup-codium-pac.sh

set -eu

APP='com.vscodium.codium'
PAC_URL='http://proxy.etu.imtld.local:1812/pac_files/sallesdouai.pac'
DATA="${XDG_DATA_HOME:-${HOME}/.local/share}"
DEST="${DATA}/applications/${APP}.desktop"

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

uid="$(id -u)"
[ "${uid}" -ne 0 ] || fail 'Run it as your user, not as root.'

# User installation first, then the system one
src=''
for dir in "${DATA}/flatpak" /var/lib/flatpak; do
    if [ -f "${dir}/exports/share/applications/${APP}.desktop" ]; then
        src="${dir}/exports/share/applications/${APP}.desktop"
        break
    fi
done
[ -n "${src}" ] || fail "${APP} is not installed through Flatpak."

mkdir -vp "${DEST%/*}"
sed "/^Exec=/s|${APP} |&--proxy-pac-url=${PAC_URL} |" "${src}" >"${DEST}"
grep -q -e '--proxy-pac-url' "${DEST}" ||
    fail "No Exec line in ${src} could be changed."
printf 'Wrote %s\n' "${DEST}"
