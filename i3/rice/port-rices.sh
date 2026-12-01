#!/usr/bin/env bash
# ============================================================================
# Import ArchDotfiles' rices (config/bspwm/rices/*) as presets of this rice:
#
#   port-rices.sh ARCHDOTFILES_DIR [rice ...]      (default: every rice but z0mbi3)
#
# For each rice: theme-<rice>.conf from its theme-config.bash (colors, bar,
# borders, terminal, dunst, default wallpaper), all of its wallpapers into
# walls/<rice>/, and its preview into previews/rice-<rice>.png for the
# desktop selector. The output is committed; re-run only to re-import.
# z0mbi3 has a hand-tuned preset (theme-z0mbi3.conf) and is skipped unless
# named explicitly.
#
# Mapping (theme-config.bash -> preset):
#   bg / fg / grey                 BACKGROUND / FOREGROUND / FOREGROUND_ALT
#   accent_color                   BACKGROUND_ALT (module surface), PAL_PILL
#   rofi_selected / FOCUSED_BC     ACCENT / ACCENT_ALT, BORDER_ACTIVE
#   NORMAL_BC, red                 BORDER_INACTIVE, URGENT
#   the 16 colors + extended       PAL_* (bars' [color] section, kitty)
#   bg_alt / trans / bg_alpha      PAL_BG_ALT / PAL_TRANS / PAL_BAR_BG
#   main_bar                       LAYOUT ("barNN"; bar14 -> "pills")
#   BORDER_WIDTH, P_TERM_OPACITY, dunst_origin, DEFAULT_WALL
# tmux runs ArchDotfiles' mono style in colour39 (its .tmux.conf) everywhere.
# ============================================================================
set -euo pipefail

SRC="${1:?usage: port-rices.sh ARCHDOTFILES_DIR [rice ...]}"
shift
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RICES_DIR="$SRC/config/bspwm/rices"
if [ $# -gt 0 ]; then
    RICES=("$@")
else
    RICES=()
    for d in "$RICES_DIR"/*/; do
        r=$(basename "$d"); [ "$r" = z0mbi3 ] || RICES+=("$r")
    done
fi

for rice in "${RICES[@]}"; do
    cfg="$RICES_DIR/$rice/theme-config.bash"
    [ -f "$cfg" ] || { echo "$rice: no theme-config.bash" >&2; continue; }
    mkdir -p "$HERE/walls/$rice"
    cp -f "$RICES_DIR/$rice/walls/"* "$HERE/walls/$rice/"
    [ -f "$RICES_DIR/$rice/preview.webp" ] && \
        convert "$RICES_DIR/$rice/preview.webp" -resize '360x>' "$HERE/previews/rice-$rice.png"
    (
        # theme-config.bash refers to $HOME/.config/bspwm/... for DEFAULT_WALL
        # shellcheck disable=SC1090
        . "$cfg"
        # i3 / dunst / kitty / rofi want #RRGGBB: rofi_* carry a trailing
        # alpha there (#RRGGBBAA), polybar-style colors a leading one
        # (#AARRGGBB). Only PAL_BG_ALT / PAL_TRANS / PAL_BAR_BG (bars only)
        # keep theirs.
        lead() { local c="$1"; [ ${#c} -eq 9 ] && c="#${c:3}"; echo "$c"; }
        trail() { local c="$1"; [ ${#c} -eq 9 ] && c="${c:0:7}"; echo "$c"; }
        for v in bg fg grey accent_color FOCUSED_BC NORMAL_BC black red green yellow blue magenta cyan white \
                 blackb redb greenb yellowb blueb magentab cyanb whiteb purple amber pink orange indigo lime bluegray; do
            printf -v "$v" '%s' "$(lead "${!v}")"
        done
        rofi_selected="$(trail "$rofi_selected")"
        bar="${main_bar:-bar01}"
        [ "$bar" = bar14 ] && bar=pills
        wall="$(basename "${DEFAULT_WALL:-wall-01.webp}")"
        title=$(sed -n 's/^#[[:space:]]*\([A-Za-z0-9]* Theme\)[[:space:]]*#*$/\1/p' "$cfg" | head -n1)
        scheme=$(sed -n 's/^# *(\(.*\)) colorscheme.*/\1/p' "$cfg" | head -n1)
        cat > "$HERE/theme-$rice.conf" <<EOF
# ============================================================================
# ${title:-$rice} -- ${scheme:+$scheme colorscheme, }imported from hcx05/ArchDotfiles
# (gh0stzk's dotfiles) by ~/.config/rice/port-rices.sh: colors, bar, borders,
# terminal, notifications and wallpapers of rices/$rice/theme-config.bash.
# Edit the values below, then run ~/.config/rice/apply-theme.sh (or switch
# to it with rice-selector.sh / switch-theme.sh $rice).
# ============================================================================

BACKGROUND="$bg"
BACKGROUND_ALT="$accent_color"   # accent_color -- the module / pill surface

FOREGROUND="$fg"
FOREGROUND_ALT="$grey"

ACCENT="$rofi_selected"          # rofi_selected
ACCENT_ALT="$FOCUSED_BC"         # FOCUSED_BC

BORDER_ACTIVE="$FOCUSED_BC"
BORDER_INACTIVE="$NORMAL_BC"

URGENT="$red"

# ---- full named palette ([color] of the Arch bars, kitty's 16 colors) ----
PAL_BLACK="$black"
PAL_RED="$red"
PAL_GREEN="$green"
PAL_YELLOW="$yellow"
PAL_BLUE="$blue"
PAL_MAGENTA="$magenta"
PAL_CYAN="$cyan"
PAL_WHITE="$white"
PAL_BLACK_BRIGHT="$blackb"
PAL_RED_BRIGHT="$redb"
PAL_GREEN_BRIGHT="$greenb"
PAL_YELLOW_BRIGHT="$yellowb"
PAL_BLUE_BRIGHT="$blueb"
PAL_MAGENTA_BRIGHT="$magentab"
PAL_CYAN_BRIGHT="$cyanb"
PAL_WHITE_BRIGHT="$whiteb"
PAL_PURPLE="$purple"
PAL_AMBER="$amber"
PAL_PINK="$pink"
PAL_ORANGE="$orange"
PAL_INDIGO="$indigo"
PAL_LIME="$lime"
PAL_GREY="$grey"
PAL_BLUE_GRAY="$bluegray"
PAL_BLUE_KALI="#367bf0"          # launcher (Kali logo; arch_icon there)
PAL_BG_ALT="$bg_alt"             # bg_alt -- transparent in ArchDotfiles
PAL_PILL="$accent_color"
PAL_TRANS="$trans"
PAL_BAR_BG="${bg_alpha:-$bg}"    # the bars' background${bg_alpha:+ (bg_alpha: translucent)}

TERMINAL_BACKGROUND="$bg"
TERMINAL_TRANSPARENCY="${P_TERM_OPACITY:-1.0}"
MENU_TRANSPARENCY="0.93"
BAR_TRANSPARENCY="1.0"

# tmux: ArchDotfiles' mono status line in colour39 (its .tmux.conf)
TERMINAL_STYLE="mono"
TERMINAL_TEXT_COLOR="colour39"

DUNST_ORIGIN="${dunst_origin:-top-right}"

WALLPAPER="\$HOME/.config/rice/walls/$rice/$wall"  # DEFAULT_WALL; all of walls/$rice in the wallpaper selector

# ---- layout ---------------------------------------------------------------
LAYOUT="$bar"             # main_bar="${main_bar:-bar01}"
BORDER_WIDTH="${BORDER_WIDTH:-0}"
FLOAT_BORDER_WIDTH="${BORDER_WIDTH:-0}"
EOF
        echo "$rice: theme-$rice.conf (LAYOUT=$bar, $(ls "$HERE/walls/$rice" | wc -l) walls)"
    )
done
