#!/usr/bin/env bash
# Input-method label of the pills bar -- ArchDotfiles' ibus-polybar.sh
# (bar14 `ibus` module): just "EN" or "中", drawn in the island's CJK font
# slot (format-font = 5). No keyboard icon and no "注音": the classic bar's
# label (scripts/ime.sh) is icon + two characters, about three times wider
# and taller than bar14's.
# Left click: input method menu, right click: EN <-> 中 (scripts/ime-menu.sh).
engine=$(ibus engine 2>/dev/null)
case "$engine" in
    "" | xkb:*) label="EN" ;;
    *) label="中" ;;
esac
menu="$HOME/.config/polybar/scripts/ime-menu.sh"
printf '%%{A1:%s menu &:}%%{A3:%s toggle &:}%s%%{A}%%{A}\n' "$menu" "$menu" "$label"
