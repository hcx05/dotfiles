#!/usr/bin/env bash
# Color picker of the pills bar -- port of ArchDotfiles bin/Colorpicker:
# pick a color on screen, copy its hex code to the clipboard and show it in
# a notification. Uses xcolor (as ArchDotfiles) when installed, else gpick
# (Kali/Debian package).
sleep 0.3
if command -v xcolor >/dev/null 2>&1; then
    color=$(xcolor -S 10 -P 150)
elif command -v gpick >/dev/null 2>&1; then
    color=$(gpick -s -o --no-newline 2>/dev/null)
else
    notify-send "Color Picker" "Install gpick (sudo apt install gpick) or xcolor" 2>/dev/null
    exit 1
fi
[ -n "$color" ] || exit 0
printf '%s' "$color" | xclip -selection clipboard
image="/tmp/colorpicker-${color#\#}.png"
convert -size 90x90 xc:"$color" "$image" 2>/dev/null
dunstify -h string:x-dunst-stack-tag:picker -i "$image" "Color Picker" "$color copied to clipboard" 2>/dev/null \
    || notify-send -i "$image" "Color Picker" "$color copied to clipboard"
