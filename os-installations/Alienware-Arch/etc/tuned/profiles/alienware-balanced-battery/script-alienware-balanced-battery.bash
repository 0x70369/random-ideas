#!/bin/bash
#
# alienware-balanced-battery: profile script.
# The shared code, and why it works this way, is in alienware-common/power-policy.bash.
#
# Also turns on Wi-Fi power saving.
# The limits sit between alienware-balanced (55/86/160 W) and alienware-battery. They are a
# starting point: compare the discharge rate in powertop with the other profiles and adjust.
#
## https://man.archlinux.org/man/tuned-profiles.7.en
## https://man.archlinux.org/man/tuned.conf.5.en
#
# shellcheck source=/dev/null
. /usr/lib/tuned/functions
# shellcheck source=/dev/null
. "${0%/*}/../alienware-common/power-policy.bash"

start() {
    # Platform profile, then PL1, PL2 and PL4 in W, and the PL1 time window (Tau) in s
    # (0 keeps the firmware's).
    # Applied in the background, after the firmware delay.
    schedule_power_policy balanced 24 36 64 28
    wifi_powersave_on
    return 0
}

stop() {
    wifi_powersave_restore
    restore_firmware_policy
    return 0
}

process "$@"
