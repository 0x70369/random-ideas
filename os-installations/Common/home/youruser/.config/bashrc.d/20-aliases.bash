# -----------------------------------------------------
# General
# -----------------------------------------------------
# Text editors
alias v="nvim"
alias vi="nvim"
alias vim="nvim"

# -----------------------------------------------------
# Shell
# -----------------------------------------------------
# Save the history, then replace the shell with a new one (nothing loads twice)
alias reload-bash="history -a; clear; exec bash"

# -----------------------------------------------------
# Applications
# -----------------------------------------------------
# yt-dlp (the other options, and the output folder, are in
# ~/.config/yt-dlp/config)
alias ytdlp-audio="yt-dlp --extract-audio -f bestaudio*"
alias ytdlp-video="yt-dlp -f bestvideo*"

## https://github.com/Matoking/protontricks#flatpak-recommended
if command -v flatpak >/dev/null 2>&1; then
    alias protontricks="flatpak run com.github.Matoking.protontricks"
    alias protontricks-launch="flatpak run --command=protontricks-launch \
        com.github.Matoking.protontricks"
fi

# -----------------------------------------------------
# USB flash drives (exfatprogs)
# -----------------------------------------------------
# See fsck.exfat(8)
alias repair-exfat="sudo fsck.exfat -spv"
