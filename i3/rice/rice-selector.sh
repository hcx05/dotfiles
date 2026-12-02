#!/usr/bin/env bash
# Desktop (rice) selector -- "桌面選擇" -- ported from gh0stzk's RiceSelector:
# a rofi icon grid to flip between full desktop presets (colors + wallpaper
# + layout), each one previewed by its own wallpaper. Bound to $mod+Shift+d
# and reachable from the top bar's paint-brush icon button; the power menu's
# "Theme" entry also calls this instead of its own inline list.
set -euo pipefail

THEME_DIR="$HOME/.config/rice"
CURRENT="$(basename "$(readlink -f "$THEME_DIR/theme.conf")")"
CURRENT="${CURRENT#theme-}"
CURRENT="${CURRENT%.conf}"

NAMES=()
for f in "$THEME_DIR"/theme-*.conf; do
    base="$(basename "$f")"
    base="${base#theme-}"
    NAMES+=("${base%.conf}")
done

selected_index=-1
for i in "${!NAMES[@]}"; do
    [ "${NAMES[$i]}" = "$CURRENT" ] && selected_index=$i
done

selected_label=$(
    # Piped straight into rofi, NOT built up in a shell variable first --
    # see bar-selector.sh's comment on the same issue: the \000 here is a
    # literal NUL byte, which a shell variable/command-substitution can't
    # hold (silently mangled -- observed live as the icon path leaking
    # into the visible row text). A pipe carries it through untouched.
    for name in "${NAMES[@]}"; do
        # shellcheck disable=SC1090 -- each preset's own WALLPAPER path,
        # used as this entry's preview icon (no separate preview.webp to
        # maintain).
        # Match up to the closing quote only, not end-of-line -- every
        # preset's WALLPAPER= line has a trailing `# comment`, which an
        # end-anchored pattern never matches (discovered live: every
        # preview came back blank, $wall was empty for all three presets).
        wall=$(sed -n 's/^WALLPAPER="\([^"]*\)".*/\1/p' "$THEME_DIR/theme-$name.conf" | head -n1)
        wall="${wall/#\$HOME/$HOME}"
        # ArchDotfiles rices: their own preview.webp (port-rices.sh)
        [ -f "$THEME_DIR/previews/rice-$name.png" ] && wall="$THEME_DIR/previews/rice-$name.png"
        label="${name^}"
        [ "$name" = "$CURRENT" ] && label="$label (current)"
        printf '%s\000icon\037%s\n' "$label" "$wall"
    # 7 x 3 = all 21 presets on one page. rofi pages the grid, and with
    # 5 x 2 opening on the current preset (z0mbi3, the 21st) showed page 3
    # with that one entry alone; continuous scrolling (-scroll-method 1)
    # dragged the whole grid along with the selection instead. No
    # scrollbar: there is nothing to scroll, and rofi's handle follows the
    # selected entry, not the view, so it moved on every arrow key.
    done | rofi -dmenu -p "Desktop" \
    -config "$HOME/.config/rofi/config.rasi" \
    -theme-str 'window {width: 1500px;} listview {columns: 7; lines: 3; flow: horizontal; fixed-height: true; scrollbar: false;} element {orientation: vertical;} element-icon {size: 180px; vertical-align: 0;} element-text {horizontal-align: 0.5;}' \
    -selected-row "$selected_index")

target=""
for name in "${NAMES[@]}"; do
    label="${name^}"
    [ "$name" = "$CURRENT" ] && label="$label (current)"
    [ "$label" = "$selected_label" ] && target="$name"
done

if [ -n "$target" ] && [ "$target" != "$CURRENT" ]; then
    # A desktop comes with its own bar, like ArchDotfiles' RiceSelector:
    # drop the taskbar selector's override (.barstyle) so the new preset's
    # LAYOUT is what shows. bar-selector.sh can still change it afterwards.
    : > "$THEME_DIR/.barstyle"
    nohup "$THEME_DIR/switch-theme.sh" "$target" >>/tmp/switch-theme.log 2>&1 &
fi
