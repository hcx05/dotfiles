#!/usr/bin/env bash
# Backlight of the pills bar -- bar14's internal/backlight module as a
# script, so a machine without a backlight (a VM) just shows nothing instead
# of polybar logging a failed module. Scroll on it to change the brightness
# (osd.sh, same as the brightness keys).
dev=$(ls /sys/class/backlight 2>/dev/null | head -n1)
[ -n "$dev" ] || exit 0
cur=$(cat "/sys/class/backlight/$dev/brightness" 2>/dev/null)
max=$(cat "/sys/class/backlight/$dev/max_brightness" 2>/dev/null)
[ -n "$cur" ] && [ "${max:-0}" -gt 0 ] || exit 0
amber=$(awk -F' *= *' '$1 == "amber" { print $2; exit }' "$HOME/.config/polybar/colors.ini" 2>/dev/null)
echo "%{F${amber:-#e0b787}}%{T2}%{T-}%{F-} $((cur * 100 / max))%"
