# Extracts any archive(s)
extract() {
    local archive
    for archive in "$@"; do
        if [[ ! -f ${archive} ]]; then
            printf "'%s' is not a valid file!\n" "${archive}" >&2
            continue
        fi
        case ${archive} in
            *.tar.* | *.tbz2 | *.tgz | *.tar) tar -xf "${archive}" ;;
            *.7z) 7z x "${archive}" ;;
            *.bz2) bunzip2 -v "${archive}" ;;
            *.exe) cabextract "${archive}" ;;
            *.gz) gunzip -v "${archive}" ;;
            *.rar) unar "${archive}" ;;
            *.xz) unxz -vv "${archive}" ;;
            *.Z) uncompress -v "${archive}" ;;
            *.zip) unzip -v "${archive}" ;;
            *.zst) unzstd -v "${archive}" ;;
            *) printf "Don't know how to extract '%s'\n" "${archive}" >&2 ;;
        esac
    done
}

# Searches for text in all files below the current folder (case-insensitive,
# binaries skipped, with file names and line numbers)
findtext() {
    # shellcheck disable=SC2312 # interactive pipeline
    grep -iIHrn --color=always -- "$1" . | less -R
}

# Copy/move, then go to the destination if it's a directory
cpgo() {
    cp -v -- "$1" "$2" || return
    [[ ! -d $2 ]] || builtin cd -- "$2" || return
}
mvgo() {
    mv -v -- "$1" "$2" || return
    [[ ! -d $2 ]] || builtin cd -- "$2" || return
}

# Create and go to the directory
mkdirgo() {
    mkdir -vp -- "$1" && builtin cd -- "$1" || return
}

# Goes up a number of directories (goup 4); one if none is given
goup() {
    local i path=
    for ((i = 0; i < ${1:-1}; i++)); do
        path+=../
    done
    builtin cd -- "${path:-.}" || return
}

# Internal and external IP addresses
whatsmyip() {
    local internal external
    internal=$(ip route get 1.1.1.1) || return
    internal=${internal#* src }
    external=$(curl -4s ifconfig.me) || return
    printf 'Internal IP: %s\nExternal IP: %s\n' "${internal%% *}" \
        "${external}"
}

# Formats a partition of a USB drive or SD card as exFAT, after checking that
# it's on a USB drive or an SD card (never NVMe, SATA or eMMC) and not
# mounted, and asking for confirmation. Cards in a built-in reader are
# mmcblk devices with no TRAN; eMMC is mmcblk too, so the sysfs type
# ("SD" or "MMC") tells them apart.
# Usage: format-exfat PARTITION [LABEL]   (e.g. format-exfat /dev/sda1)
# The cluster size is mkfs.exfat's default for the size. The FAT and cluster
# heap are aligned to half the SD Association's boundary unit for the size,
# as mkfs.exfat(8) recommends (its own default is 1 MiB).
format-exfat() {
    local part=${1:?Usage: format-exfat PARTITION [LABEL]}
    local disk tran type mounts size align
    disk=$(lsblk -ndo PKNAME -- "${part}") || return
    if [[ -z ${disk} ]]; then
        printf '%s is not a partition\n' "${part}" >&2
        return 1
    fi
    tran=$(lsblk -ndo TRAN -- "/dev/${disk}") || return
    type=$(cat "/sys/block/${disk}/device/type" 2>/dev/null) || type=
    if [[ ${tran} != usb && ${type} != SD ]]; then
        printf '%s is not on a USB drive or SD card\n' "${part}" >&2
        return 1
    fi
    mounts=$(lsblk -no MOUNTPOINTS -- "${part}") || return
    if [[ -n ${mounts} ]]; then
        printf '%s is mounted\n' "${part}" >&2
        return 1
    fi
    size=$(($(lsblk -bndo SIZE -- "${part}") >> 30)) # GiB
    if ((size <= 32)); then align=2M
    elif ((size <= 128)); then align=8M
    elif ((size <= 512)); then align=16M
    else align=32M; fi
    lsblk -o NAME,SIZE,FSTYPE,LABEL,MODEL,TRAN -- "/dev/${disk}"
    read -rp "Erase ${part}? [y/N] " || return
    [[ ${REPLY} == [yY] ]] || return 1
    sudo mkfs.exfat -b "${align}" ${2:+-L "$2"} -- "${part}"
}
