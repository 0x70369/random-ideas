#
# /etc/bash.bashrc
#
## https://wiki.archlinux.org/title/Bash
## https://man.archlinux.org/man/bash.1#INVOCATION

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Prevent doublesourcing
if [[ -z "${BASHRCSOURCED}" ]] ; then
    BASHRCSOURCED="Y"
    # the check is bash's default value
    [[ "${PS1}" = '\s-\v\$ ' ]] && PS1='[\u@\h \W]\$ '
    # The single quotes are on purpose: PROMPT_COMMAND expands them at each
    # prompt, not here.
    # shellcheck disable=SC2016
    case ${TERM} in
        Eterm*|alacritty*|aterm*|foot*|gnome*|konsole*|kterm*|putty*|\
        rxvt*|tmux*|xterm*)
            PROMPT_COMMAND+=('printf "\033]0;%s@%s:%s\007" "${USER}" "${HOSTNAME%%.*}" "${PWD/#$HOME/\~}"')
            ;;
        screen*)
            PROMPT_COMMAND+=('printf "\033_%s@%s:%s\033\\" "${USER}" "${HOSTNAME%%.*}" "${PWD/#$HOME/\~}"')
            ;;
        *) ;;
    esac
fi

if [[ -r /usr/share/bash-completion/bash_completion ]]; then
    . /usr/share/bash-completion/bash_completion
fi

if [[ -r "/etc/bash.bash_aliases" ]]; then
    . "/etc/bash.bash_aliases"
fi

if [[ -r "/usr/share/doc/pkgfile/command-not-found.bash" ]]; then
    . "/usr/share/doc/pkgfile/command-not-found.bash"
fi
