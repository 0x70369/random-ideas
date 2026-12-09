# -----------------------------------------------------
# Campus proxy (portable system only)
# -----------------------------------------------------
# On the classroom PCs of IMT Nord Europe the web is only reachable
# through the proxy in the network's PAC file (see
# setup-imt-campus-wired.sh). Each new shell sets the proxy variables while
# a classroom profile ("Conexão com fio Campus IMT NE", followed or not by
# the room, e.g. " PPI") is active and clears them otherwise; in a shell
# that was already open when the connection changed, run "campus-proxy".
# sudo keeps the variables through /etc/sudoers.d/proxy-env. Root's own
# shells (sudo -i, su) don't load this file and get no proxy.
campus_proxy() {
    local proxy='http://10.100.1.4:8080'
    # grep's status is the one that matters here, not nmcli's
    # shellcheck disable=SC2312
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
