# Fastfetch on pseudo-terminals only (terminal emulators)
## https://github.com/fastfetch-cli/fastfetch/tree/dev/presets/examples
if tty_path=$(tty) && [[ ${tty_path} == /dev/pts/* ]]; then
    fastfetch --config examples/13
fi
unset tty_path
