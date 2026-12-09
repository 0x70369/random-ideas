#!/usr/bin/env bash
#
# 13-decode-hdcd.bash <directory>
#
# Finds the FLACs with HDCD codes in a tree (about 20 bits of dynamic range
# hidden in 16-bit CD audio, on some 1990s CDs) and, for each album that has
# them, asks whether to decode them to 24-bit in place, tags and cover kept.
# Decoding restores the dynamic range the album was mastered with, but
# sounds different from a plain CD player (peak extension can expand the
# top 3 dB into 9 dB). Run it before 14, which deletes the FLACs: the
# choice is final. Most CDs have no HDCD; then it only says so.
#
## https://man.archlinux.org/man/ffmpeg-filters.1.en
## https://man.archlinux.org/man/metaflac.1.en
## https://github.com/bp0/libhdcd

# shellcheck source=common.bash
source -- "$(dirname -- "${BASH_SOURCE[0]}")/common.bash"

(( $# == 1 )) || die "usage: $0 <directory>"
src=$1
[[ -d "${src}" ]] || die "'${src}' is not a folder."
need metaflac ffmpeg

# hdcd_check FILE: prints FILE if it holds HDCD codes. Only CD audio
# (16-bit stereo) can; ffmpeg's hdcd filter accepts nothing else.
hdcd_check() {
    local format report
    format="$(metaflac --show-bps --show-channels "$1" | paste -sd ' ')"
    [[ "${format}" == "16 2" ]] || return 0
    report="$(ffmpeg -nostdin -hide_banner -nostats -i "$1" -af hdcd \
        -c:a pcm_s32le -f null - 2>&1)"
    [[ "${report}" != *"HDCD detected: yes"* ]] || printf '%s\n' "$1"
}

# hdcd_decode FILE: decodes HDCD to 24-bit in place, tags and cover kept.
# The result is written next to FILE, under a name that is not *.flac (a
# leftover is never taken for a track), then renamed over it.
hdcd_decode() {
    tmp="$(mktemp -p "${1%/*}" --suffix=.hdcdtmp .XXXXXX)"
    trap 'rm -f -- "${tmp}"' EXIT
    ffmpeg -nostdin -v error -y -i "$1" -map 0 -c:v copy -af hdcd \
        -c:a flac -compression_level 8 -sample_fmt s32 \
        -bits_per_raw_sample 24 -fflags +bitexact -flags:a +bitexact \
        -f flac "${tmp}"
    chmod --reference="$1" -- "${tmp}"
    mv -f -- "${tmp}" "$1"
    echo "HDCD decoded: $1"
}

total="$(find "${src}" -type f -iname '*.flac' | wc -l)"
(( total > 0 )) || die "no FLAC in '${src}'."
echo "Checking ${total} FLAC file(s) for HDCD..."
hdcd="$(find "${src}" -type f -iname '*.flac' -print0 | each hdcd_check |
    sort)"
if [[ -z "${hdcd}" ]]; then
    echo "No HDCD found."
    exit 0
fi

mapfile -t hdcd_files <<<"${hdcd}"
declare -A count=()
for f in "${hdcd_files[@]}"; do
    album="$(album_of "${f%/*}")"
    count["${album}"]=$(( ${count["${album}"]:-0} + 1 ))
done
decode=()
for album in "${!count[@]}"; do
    echo
    echo "HDCD in ${count["${album}"]} track(s) of: ${album}"
    reply=""
    until [[ "${reply}" =~ ^[YyNn]$ ]]; do
        read -rp "Decode HDCD for this album? [y/n] " reply ||
            die "no answer; nothing was decoded."
    done
    [[ "${reply}" =~ ^[Yy]$ ]] || continue
    for f in "${hdcd_files[@]}"; do
        a="$(album_of "${f%/*}")"
        [[ "${a}" != "${album}" ]] || decode+=("${f}")
    done
done
if (( ${#decode[@]} == 0 )); then
    echo "Nothing decoded."
    exit 0
fi
printf '%s\0' "${decode[@]}" | each hdcd_decode
echo "Done: ${#decode[@]} file(s) decoded. Next: ./14-convert-to-opus.bash"
