#!/bin/bash

# -----------------------------------------------------
# Notes
# -----------------------------------------------------
# This file is useless by itself. Make sure it is sourced by Bash.
# You can do this by adding the snippet below in the global configuration file. On Arch Linux, said file is: /etc/bash.bashrc

# if [ -r "/etc/bash.bash_aliases" ]; then
#     . "/etc/bash.bash_aliases"
# fi

# Even though this file was written for Bash, >almost< everything here is POSIX-compatible,
# so you should be able to use this anywhere with minimal friction.

# This file was written for Arch Linux btw, some aliases aren't applicable for other distros.

# To temporarily bypass an alias, you can precede the command with a "\" or write its absolute path.
# E.g. the ls command is aliased, but to use the normal ls command you would type "\ls" or "/bin/ls".

# When in doubt over the stuff configured here, >>>read the manual pages<<< (and possibly the wiki for your distro, if it exists).

# -----------------------------------------------------
# Functions
# -----------------------------------------------------
# Function to conditionally add aliases
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# -----------------------------------------------------
# Customization
# -----------------------------------------------------
# neofetch aliases
if command_exists fastfetch; then
    alias nf="fastfetch"
    alias neofetch="fastfetch"
    alias pf="fastfetch"
    alias ff="fastfetch"
fi

# ls aliases
if command_exists eza; then
    # For icons to be well displayed, use a nerd font
    alias eza="eza -ah --icons=auto --color=auto"
    alias ls="eza"
    alias ll="eza -l"
    alias lr="eza -R"

    # Recurse as a tree ==> -T
    ## -L (level, optional) controls how deep the tree goes
    ### A numerical argument is required: lT -L x
    alias lT="eza -T"
    alias llt="lT -l"

    # Sort by OPTION ==> -s OPTION ("lm", not "ld", so the linker isn't shadowed)
    alias lx="eza -ls Extension"
    alias lz="eza -ls size"
    alias lm="eza -ls modified"
else
    alias ls="ls -Ah --color=auto"
    alias ll="ls -l"
    alias lr="ls -R"

    # Sort by OPTION
    alias lx="ls -lX"
    alias lz="ls -lS"
    alias lm="ls -lt"
fi

alias dir="dir -Ash --color=auto"
alias vdir="vdir -Ash --color=auto"

alias grep="grep --color=auto"
alias fgrep="grep -F"
alias egrep="grep -E"

# Clear screen for real (it does not work in Terminology)
alias cls='printf "\033c"'

if command_exists tldr; then
    alias tldr="tldr --color=auto"
fi

# cat with wings
if command_exists bat; then
    alias cat="bat --color=auto -P"
fi

# -----------------------------------------------------
# System
# -----------------------------------------------------
# Network
alias ping="ping -c 7"
alias test-internet="ping ping.archlinux.org"
alias reset-network="sudo systemctl restart systemd-resolved.service NetworkManager.service && sudo firewall-cmd --reload"
alias openports="ss -tulpn"

# Campus proxy: on the classroom PCs of IMT Nord Europe the web is only
# reachable through the proxy in the network's PAC file (see
# setup-imt-campus-wired.sh). Each new shell sets the proxy variables while
# a classroom profile ("Conexão com fio Campus IMT NE", followed or not by
# the room, e.g. " PPI") is active and clears them otherwise; in a shell
# that was already open when the connection changed, run "campus-proxy".
# sudo keeps the variables through /etc/sudoers.d/proxy-env.
campus_proxy() {
    local proxy='http://10.100.1.4:8080'
    if command -v nmcli >/dev/null 2>&1 &&
        nmcli -t -f NAME connection show --active 2>/dev/null |
        grep -q '^Conexão com fio Campus IMT NE'; then
        export http_proxy="${proxy}" https_proxy="${proxy}"
        export no_proxy='localhost,127.0.0.1,10.0.0.0/8,.imtld.local'
    elif [[ "${http_proxy-}" = "${proxy}" ]]; then
        # Only clear what this function set
        unset http_proxy https_proxy no_proxy
    fi
}
campus_proxy
alias campus-proxy="campus_proxy"

# Power options
alias suspend="systemctl suspend"
alias hibernate="systemctl hibernate"
alias soft-reboot="systemctl soft-reboot"

# Safety settings
# Verbose output by default, as "command:flag"; each command is aliased only
# if it exists. btrfs's -v comes before the subcommand, so "btrfs balance ..."
# is verbose; chattr is the odd one out with -V.
verbose_cmds=(rmdir:-v chmod:-v chown:-v chgrp:-v mount:-v umount:-v
    btrfs:-v rsync:-v shred:-v chattr:-V
    bunzip2:-v gunzip:-v unxz:-v uncompress:-v unzstd:-v
    fsck.exfat:-v trash:-v)
for entry in "${verbose_cmds[@]}"; do
    cmd="${entry%%:*}"
    if command_exists "${cmd}"; then
        # shellcheck disable=SC2139  # meant to expand now, once per command
        alias "${cmd}"="${cmd} ${entry#*:}"
    fi
done
alias mkdir="mkdir -vp"
alias cp="cp -iv"
alias mv="mv -iv"
alias ln="ln -biv"
alias rm="rm -Iv"

# Remove a directory and all files inside it
alias rmd="rm -r"

# Safer alternative to rm
if command_exists trash; then
    alias del="trash"
fi

# Chris Titus Tech's Linux Utility: https://github.com/ChrisTitusTech/linutil
# It asks for sudo by itself when a task needs it.
if command_exists curl; then
    alias LinUtil="curl -fsSL https://www.christitus.com/linux | sh"
fi

# ps aliases
alias pst="ps auxf"
alias p="pgrep -af" # Search running processes by name or command line

if command_exists multitail; then
    alias multitail="multitail --no-repeat -c"
fi

alias rebuild-initramfs="sudo mkinitcpio -P"

# -----------------------------------------------------
# Convenience stuff
# -----------------------------------------------------
alias log-out='loginctl terminate-user "$USER"'
alias lock-session="loginctl lock-session"
alias which-filetype="xdg-mime query filetype"

alias c='clear'
alias e='exit'

# Alias for accessing the Arch Wiki offline in a terminal 
# Suggestion by Mental Outlaw: https://www.youtube.com/watch?v=Dg2Lek-xN70&t=324s
# Requires the "wikiman" and "arch-wiki-docs" packages
if command_exists wikiman; then
    alias archwiki="wikiman -s arch"
fi

# Show current date
alias da='date "+%Y-%m-%d %A %T %Z"'

# Add an "alert" alias for long running commands. Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Search files in the current folder. Usage: f <search string>
alias f="find . | grep "

# Search command line history. Usage: h <search string>
alias h="history | grep "

# See if a command is aliased, a file, or a built-in command
alias check-command="command -V"

# Count all files (recursively) in the current folder
# shellcheck disable=SC2154  # t is the alias' own loop variable
alias count-files='for t in f:files l:links d:directories; do printf "%s %s\n" "$(find . -type "${t%%:*}" | wc -l)" "${t#*:}"; done 2>/dev/null'

# Aliases for archives
alias tar="tar -a --acls --selinux --xattrs --totals --checkpoint=.10000"
# tar's "-a" picks the compression from the archive's suffix when creating
# one; reading detects it by itself.

# --checkpoint=.10000 makes tar print a dot on stdout after processing
# 10000 records (by default, each record is 10 KiB), or 100 MiB.
# This allows you to have a makeshift progress bar on your screen.

## Usage: <alias> <output archive file> <input files>
alias mktar="tar -cvf"

## Usage: <alias> <archive>
alias untar="tar -xf"

# -----------------------------------------------------
# Non-root user stuff
# -----------------------------------------------------
if [[ "${EUID}" -ne 0 ]]; then
    alias root="sudo -i"

    if command_exists flatpak; then
        alias flatpak="flatpak --user"
    fi

    # Make the shell expand aliases after sudo
    alias sudo='sudo '
fi

# -----------------------------------------------------
# Cleanup
# -----------------------------------------------------
# The functions and variables defined here should not be available beyond this
# file's scope. Users can define custom functions in their individual
# configuration.
unset -f command_exists
unset cmd entry verbose_cmds
