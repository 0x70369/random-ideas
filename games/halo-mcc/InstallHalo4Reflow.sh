#!/bin/sh
# Install or remove the Halo 4 Reflow Spartan Ops maps as symbolic links.
# Usage: InstallHalo4Reflow.sh [install | remove]; no argument shows status.
# Change $h4 if MCC is in another Steam library (or installed outside of Steam).
# I installed the mod inside halo4/mods, change $mod if you use anothe location.
## https://www.nexusmods.com/halothemasterchiefcollection/mods/852
## https://man.archlinux.org/man/ln.1
set -eu

steam=${HOME}/.steam/root/steamapps/common
h4=${H4:-${steam}/Halo The Master Chief Collection/halo4}
mod=${h4}/mods/reflow/halo4/maps-spartanops
game=${h4}/maps

case ${1:-} in
    install | remove | '') ;;
    *) echo "Usage: ${0##*/} [install | remove]" >&2; exit 2 ;;
esac
[ -d "${game}" ] || { echo "Game folder not found: ${game}" >&2; exit 1; }

# $1 = mod map, $2 = game map. Link, backing up the original (a newer one
# from a game update replaces an old backup).
link() {
    if [ -L "$2" ]; then
        echo "Already linked: ${2##*/}"
    else
        ln -bsv -S .bak -- "$1" "$2"
    fi
}

# $1 = game map. Remove the link, then restore the original.
restore() {
    if [ -L "$1" ]; then
        rm -v -- "$1"
    fi
    if [ ! -e "$1.bak" ]; then
        return
    fi
    if [ -e "$1" ]; then
        echo "Kept ${1##*/}.bak: ${1##*/} is not a link." >&2
        return
    fi
    mv -v -- "$1.bak" "$1"
}

total=0 linked=0
for m in "${mod}"/*.map; do
    [ -e "${m}" ] || { echo "No .map files in ${mod}" >&2; exit 1; }
    f=${game}/${m##*/}
    case ${1:-} in
        install) link "${m}" "${f}" ;;
        remove) restore "${f}" ;;
        *) ;;
    esac
    total=$((total + 1))
    if [ -L "${f}" ]; then
        linked=$((linked + 1))
    fi
done
echo "Reflow maps linked: ${linked} of ${total}."
