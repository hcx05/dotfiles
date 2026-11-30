#!/usr/bin/env bash
# Bluetooth state of the pills bar -- port of ArchDotfiles bin/
# bluetooth-polybar.sh (colors now from this rice's polybar colors.ini).
# Prints nothing when there is no Bluetooth hardware / service.
[ -d /sys/class/bluetooth ] || exit 0
command -v bluetoothctl >/dev/null 2>&1 || exit 0
systemctl is-active bluetooth.service >/dev/null 2>&1 || exit 0

colors_ini="$HOME/.config/polybar/colors.ini"
on=$(awk -F' *= *' '$1 == "blue" { print $2; exit }' "$colors_ini" 2>/dev/null)
off=$(awk -F' *= *' '$1 == "grey" { print $2; exit }' "$colors_ini" 2>/dev/null)

if bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
    echo "%{F${on:-#ffffff}}󰂯%{F-}"
else
    echo "%{F${off:-#666666}}󰂲%{F-}"
fi
