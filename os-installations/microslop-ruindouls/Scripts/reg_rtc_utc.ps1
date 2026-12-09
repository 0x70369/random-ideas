#Requires -RunAsAdministrator
# Keep the hardware clock in UTC, as Linux does, for dual boot. Not a policy
# and undocumented by Microsoft.
# https://wiki.archlinux.org/title/System_time#UTC_in_Microsoft_Windows
. "${PSScriptRoot}\common.ps1"

$tz = 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation'
Set-RegValue $tz RealTimeIsUniversal 1
