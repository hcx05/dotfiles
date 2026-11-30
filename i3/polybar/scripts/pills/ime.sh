#!/usr/bin/env bash
# Input-method label of the pills bar: this rice's own polybar ime.sh
# (ibus engine -> EN / 注音 / ZH, click to switch), drawn in bar14's cyan.
cyan=$(awk -F' *= *' '$1 == "cyan" { print $2; exit }' "$HOME/.config/polybar/colors.ini" 2>/dev/null)
IME_ACCENT="${cyan:-#93cee9}" IME_FG="${cyan:-#93cee9}" exec "$HOME/.config/polybar/scripts/ime.sh"
