#!/bin/sh
# Copy the system files (boot/, etc/, usr/, var/) of Common and of one
# machine folder to /, showing the diff and asking before each file that
# changed. A file in the machine folder replaces the one with the same path
# in Common.
#
# Usage (as root): deploy-system.sh MACHINE
#   MACHINE: the machine folder next to this script, e.g. Alienware-Arch
#
# Files are copied, not symlinked: root must not read files that the user can
# edit. Existing files keep their owner and mode, only the content changes.
# New files get 0755 if executable in the repository, 0644 otherwise and
# 0440 in sudoers.d (checked with visudo first). On the ESP (/boot, FAT),
# which has no Unix permissions, they are copied as they are. Destinations
# that are symlinks are skipped.
#
## https://man.archlinux.org/man/install.1
## https://www.sudo.ws/docs/man/visudo.man/

set -eu

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

[ "$#" -eq 1 ] || fail 'Usage: deploy-system.sh MACHINE'
uid=$(id -u)
[ "${uid}" -eq 0 ] || fail 'Run as root.'

repo=$(cd -P -- "$(dirname -- "$0")" && pwd -P)
common=${repo}/Common
machine=${repo}/$1
[ "$1" != Common ] && [ -d "${machine}" ] || fail "No machine folder: $1"

# Prints the system files of a folder, relative to it (/etc/...). Only these
# top-level folders hold them; home/, docs/ and loose files are left out.
list() {
    for dir in boot etc usr var; do
        [ -d "$1/${dir}" ] || continue
        find "$1/${dir}" -type f -print
    done | sed "s#^$1##"
}

# Installs $1 as $2 after showing what changes and asking
deploy() {
    src=$1
    dst=$2
    if [ -L "${dst}" ]; then
        printf 'Skipped, destination is a symlink: %s\n' "${dst}"
        return 0
    fi
    if [ -e "${dst}" ]; then
        cmp -s -- "${src}" "${dst}" && return 0
        diff -u -- "${dst}" "${src}" || :
    else
        printf 'New file: %s\n' "${dst}"
    fi
    printf 'Install %s? [y/N] ' "${dst}"
    read -r answer </dev/tty
    case ${answer} in
        y | Y) ;;
        *) return 0 ;;
    esac

    mode=0644
    [ -x "${src}" ] && mode=0755
    case ${dst} in
        /etc/sudoers.d/*)
            visudo -cqf "${src}" || fail "Invalid sudoers file: ${src}"
            mode=0440
            ;;
        *) ;;
    esac

    if [ -e "${dst}" ]; then
        cat -- "${src}" >"${dst}"
    elif [ "${dst#/boot/}" != "${dst}" ]; then
        mkdir -p -- "$(dirname -- "${dst}")"
        cp -- "${src}" "${dst}"
    else
        install -D -m "${mode}" -- "${src}" "${dst}"
    fi
}

list "${common}" | while IFS= read -r file; do
    [ -e "${machine}${file}" ] || deploy "${common}${file}" "${file}"
done
list "${machine}" | while IFS= read -r file; do
    deploy "${machine}${file}" "${file}"
done

printf 'Done. Reload what changed (e.g. systemctl daemon-reload).\n'
