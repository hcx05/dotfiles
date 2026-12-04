#!/usr/bin/env bash
# Regenerates every color AND size file of the rice:
#   colors  from ~/.config/rice/theme.conf
#   sizes   from ~/.config/rice/sizes.conf (design px at scale 1.0), each
#           multiplied by the display scale ~/.config/rice/scale/autoscale
#           detected for the current screen -- nothing below writes a pixel
#           size that did not go through px().
# Run this after editing either file, then reload i3 (Mod+Shift+c) and
# restart polybar/picom/dunst (or just log out and back in). A screen change
# re-runs it by itself (scale/on-change).
set -euo pipefail

THEME_DIR="$HOME/.config/rice"
# Sizes first, theme second: a preset may override any design size.
# shellcheck source=sizes.conf
source "$THEME_DIR/sizes.conf"
# shellcheck source=theme.conf
source "$THEME_DIR/theme.conf"
# Per-machine overrides of any size above, not in git
[ -r "$THEME_DIR/sizes.local.conf" ] && source "$THEME_DIR/sizes.local.conf"
# RICE_SCALE / RICE_DPI (1 / 96 until autoscale has run once) + scale_px
# shellcheck source=scale/scale-lib.sh
source "$THEME_DIR/scale/scale-lib.sh"

# design px -> px on this screen
px() { scale_px "$1"; }

# i3 scales the pixel values in its config BY ITSELF -- ceil(value * dpi/96)
# -- but only once Xft.dpi/96 reaches 1.25; below that it uses them as they
# are (measured on i3 4.23: dpi 115 -> untouched, dpi 120 -> x1.25). So a
# size that has to come out as N real pixels is written as:
#   i3_conf_px N       the config value that lands closest to N
#   i3_conf_px N up    ... that lands on N or just above (strips that must
#                      not be undercut: the bar / dock reservation)
# and i3_real_px V is what i3 then really draws for a config value V.
i3_conf_px() {
  awk -v e="$1" -v d="$RICE_DPI" -v mode="${2:-}" 'BEGIN {
    s = d / 96
    if (s < 1.25) { print e; exit }
    x = e / s
    # the outer gap is negative, so round away from zero by sign, not with
    # int(x + 0.5) -- that truncates towards zero and loses a pixel there
    if (mode == "up") x = (x > int(x)) ? int(x) + 1 : int(x)
    else x = (x >= 0) ? int(x + 0.5) : -int(-x + 0.5)
    if (e > 0 && x < 1) x = 1
    print x
  }'
}
i3_real_px() {
  awk -v x="$1" -v d="$RICE_DPI" 'BEGIN {
    s = d / 96
    if (s < 1.25) { print x; exit }
    v = x * s
    print (v > int(v)) ? int(v) + 1 : int(v)
  }'
}

strip_hash() { echo "${1#\#}"; }

# Named palette (PAL_*): the pills bar (LAYOUT="pills", ArchDotfiles bar14)
# colors each module by name, and kitty takes the 16 terminal colors from
# it. Only theme-z0mbi3.conf sets the real ones; every other preset falls
# back to its own accent colors here, so the pills bar keeps that preset's
# look (mono stays black & white) instead of breaking.
PAL_SET=${PAL_BLACK:+1}
PAL_BLACK="${PAL_BLACK:-$BORDER_INACTIVE}"
PAL_RED="${PAL_RED:-$URGENT}"
PAL_GREEN="${PAL_GREEN:-$ACCENT_ALT}"
PAL_YELLOW="${PAL_YELLOW:-$ACCENT}"
PAL_BLUE="${PAL_BLUE:-$ACCENT_ALT}"
PAL_MAGENTA="${PAL_MAGENTA:-$ACCENT}"
PAL_CYAN="${PAL_CYAN:-$ACCENT_ALT}"
PAL_WHITE="${PAL_WHITE:-$FOREGROUND}"
PAL_BLACK_BRIGHT="${PAL_BLACK_BRIGHT:-$FOREGROUND_ALT}"
PAL_RED_BRIGHT="${PAL_RED_BRIGHT:-$PAL_RED}"
PAL_GREEN_BRIGHT="${PAL_GREEN_BRIGHT:-$PAL_GREEN}"
PAL_YELLOW_BRIGHT="${PAL_YELLOW_BRIGHT:-$PAL_YELLOW}"
PAL_BLUE_BRIGHT="${PAL_BLUE_BRIGHT:-$PAL_BLUE}"
PAL_MAGENTA_BRIGHT="${PAL_MAGENTA_BRIGHT:-$PAL_MAGENTA}"
PAL_CYAN_BRIGHT="${PAL_CYAN_BRIGHT:-$PAL_CYAN}"
PAL_WHITE_BRIGHT="${PAL_WHITE_BRIGHT:-#FFFFFF}"
PAL_PURPLE="${PAL_PURPLE:-$ACCENT}"
PAL_AMBER="${PAL_AMBER:-$ACCENT_ALT}"
PAL_PINK="${PAL_PINK:-$ACCENT}"
PAL_ORANGE="${PAL_ORANGE:-$ACCENT}"
PAL_INDIGO="${PAL_INDIGO:-$ACCENT_ALT}"
PAL_LIME="${PAL_LIME:-$ACCENT_ALT}"
PAL_GREY="${PAL_GREY:-$FOREGROUND_ALT}"
PAL_BLUE_GRAY="${PAL_BLUE_GRAY:-$FOREGROUND_ALT}"
# The Kali logo on every bar's launcher follows the theme's main color
# (ACCENT, like the classic bar's launcher); KALI_LOGO_COLOR overrides it.
PAL_BLUE_KALI="${KALI_LOGO_COLOR:-$ACCENT}"
# ArchDotfiles-only names ([color] in polybar/colors.ini): bg-alt / trans
# are fully transparent there (#00 alpha), pill is the module surface
# (accent_color), the bar background may carry an alpha (bg_alpha).
PAL_BG_ALT="${PAL_BG_ALT:-$BACKGROUND_ALT}"
PAL_PILL="${PAL_PILL:-$BACKGROUND_ALT}"
PAL_TRANS="${PAL_TRANS:-#00000000}"
PAL_BAR_BG="${PAL_BAR_BG:-$BACKGROUND}"

# Fixed neutral black for the kitty terminal canvas specifically -- NOT
# derived from $BACKGROUND. $BACKGROUND is deliberately a near-black tinted
# with the theme hue (green-black / purple-black) and that's fine as a
# solid, opaque surface (i3 borders, polybar, tab bar), but once kitty
# blends it with the desktop via background_opacity, that tint becomes
# visible as a colored haze over the transparent terminal background. Using
# plain black here keeps the terminal canvas neutral across every theme
# while the accent/foreground colors still carry the theme color.
TERM_BACKGROUND="${TERMINAL_BACKGROUND:-#000000}"
# Terminal text color: presets may set TERMINAL_FOREGROUND to give kitty a
# different text color than the bar/menus (mono: pure white); otherwise it
# just follows FOREGROUND.
TERM_FOREGROUND="${TERMINAL_FOREGROUND:-$FOREGROUND}"

# alpha byte (00-ff) from a 0.0-1.0 float, for AARRGGBB hex strings
alpha_byte() { awk -v a="$1" 'BEGIN{printf "%02x", (a*255)+0.5}'; }

BG_NOHASH=$(strip_hash "$BACKGROUND")
BGALT_NOHASH=$(strip_hash "$BACKGROUND_ALT")
FG_NOHASH=$(strip_hash "$FOREGROUND")
FGALT_NOHASH=$(strip_hash "$FOREGROUND_ALT")
ACCENT_NOHASH=$(strip_hash "$ACCENT")
ACCENTALT_NOHASH=$(strip_hash "$ACCENT_ALT")
BORDERACT_NOHASH=$(strip_hash "$BORDER_ACTIVE")
BORDERINACT_NOHASH=$(strip_hash "$BORDER_INACTIVE")
URGENT_NOHASH=$(strip_hash "$URGENT")

BAR_ALPHA=$(alpha_byte "$BAR_TRANSPARENCY")
MENU_ALPHA=$(alpha_byte "$MENU_TRANSPARENCY")

DUNST_TRANSPARENCY_PCT=$(awk -v t="$MENU_TRANSPARENCY" 'BEGIN{printf "%d", (1-t)*100}')

# ---------------------------------------------------------------- i3 -----
# i3's `include` directive does NOT propagate `set` variables back to the
# parent file (variable substitution is a preprocessing pass done before
# includes are resolved), so the color `set` lines are injected directly
# into i3/config between markers instead of a separate included file.
I3_CONFIG="$HOME/.config/i3/config"
I3_COLOR_BLOCK=$(cat <<EOF
# BEGIN GENERATED COLORS (regenerated by ~/.config/rice/apply-theme.sh)
set \$bg          $BACKGROUND
set \$bg_alt      $BACKGROUND_ALT
set \$fg          $FOREGROUND
set \$fg_alt      $FOREGROUND_ALT
set \$accent      $ACCENT
set \$accent_alt  $ACCENT_ALT
set \$border_active   $BORDER_ACTIVE
set \$border_inactive $BORDER_INACTIVE
set \$urgent      $URGENT
# END GENERATED COLORS
EOF
)
# Replaces everything between "# BEGIN <name>" and "# END <name>" in
# i3/config with $2 (which carries its own BEGIN/END marker lines).
replace_i3_block() {
  awk -v name="$1" -v block="$2" '
    $0 ~ "# BEGIN " name { print block; skip=1; next }
    $0 ~ "# END " name { skip=0; next }
    !skip { print }
  ' "$I3_CONFIG" > "$I3_CONFIG.tmp" && mv "$I3_CONFIG.tmp" "$I3_CONFIG"
}
replace_i3_block "GENERATED COLORS" "$I3_COLOR_BLOCK"

# ------------------------------------------------------------- layout ----
# LAYOUT="classic" (purple/green -- the default when a preset doesn't set
#   it): full-width bar/mainbar docked at the top; i3 reserves its strip
#   on its own (polybar is a regular dock client there).
# LAYOUT="dock" (mono): floating outlined bar/monobar at the top plus the
#   Ubuntu-style app dock (~/.config/rice/dock/dock.py) on the right edge.
#   Both are override-redirect, so i3 reserves NOTHING for them by itself --
#   the numbers below are what keeps windows off them:
#     layout.json -> maximize-toggle.py / default-size.py /
#                    fix-maximized-on-output-change.py (floating windows),
#                    and the dock's own geometry/colors
#     i3 gaps     -> tiled windows (workspace 4)
#
# BAR STYLE OVERRIDE (bar-selector.sh / $mod+Shift+t): the taskbar style is
# normally whatever the active color theme's own LAYOUT says (mono = dock,
# purple/green = classic), but it's a genuinely separate axis from color --
# ~/.config/rice/.barstyle, when present and non-empty, wins over the
# theme's own LAYOUT so "taskbar選擇" can mix any bar style with any color
# theme. Written only by bar-selector.sh; absent/empty means "follow the
# theme" (original behavior, unchanged).
BARSTYLE_OVERRIDE_FILE="$THEME_DIR/.barstyle"
if [ -s "$BARSTYLE_OVERRIDE_FILE" ]; then
    LAYOUT="$(tr -d ' \t\n\r' < "$BARSTYLE_OVERRIDE_FILE")"
fi
LAYOUT="${LAYOUT:-classic}"
# LAYOUT="barNN": one of ArchDotfiles' bars, ported by
# ~/.config/polybar/arch/port-bars.py (bar14 is LAYOUT="pills").
ARCH_BAR=""
case "$LAYOUT" in
  bar[0-9]*) [ -f "$HOME/.config/polybar/arch/$LAYOUT/config.ini" ] && ARCH_BAR="$LAYOUT" || LAYOUT=classic ;;
esac
# The monobar's width / horizontal offset are percentages of the screen (a
# centered island), not pixel sizes -- they never go through px().
TOPBAR_WIDTH="${TOPBAR_WIDTH:-76%}"
TOPBAR_OFFSET_X="${TOPBAR_OFFSET_X:-12%}"

# Every design size from sizes.conf / the preset, in real px for this screen.
# (DOCK_LENGTH is a ratio of the screen height, not a size -- not scaled.)
GAP_INNER_PX=$(px "$GAP_INNER")
GAP_OUTER_PX=$(px "$GAP_OUTER")
BORDER_PX=$(px "$BORDER_WIDTH")
FLOAT_BORDER_PX=$(px "$FLOAT_BORDER_WIDTH")
WINDOW_MARGIN_PX=$(px "$WINDOW_MARGIN")   # gap kept around maximized windows
# pills (z0mbi3): z0mbi3's bspwm spacing instead -- padding 1 + window_gap 5
# on every side, below the bars too (sizes.conf PILLS_WINDOW_GAP)
# -- and with every other ArchDotfiles bar (LAYOUT="barNN")
{ [ "${LAYOUT:-}" = "pills" ] || [ -n "$ARCH_BAR" ]; } && WINDOW_MARGIN_PX=$(px "${PILLS_WINDOW_GAP:-6}")
MAINBAR_HEIGHT_PX=$(px "$MAINBAR_HEIGHT")
EDGE_GAP_PX=$(px "$EDGE_GAP")
TOPBAR_HEIGHT_PX=$(px "$TOPBAR_HEIGHT")
TOPBAR_BORDER_PX=$(px "$TOPBAR_BORDER")
DOCK_ICON_PX=$(px "$DOCK_ICON_SIZE")
DOCK_MIN_ICON_PX=$(px "$DOCK_MIN_ICON_SIZE")
DOCK_OUTLINE_PX=$(px "$DOCK_OUTLINE")
DOCK_BUTTON_MARGIN_PX=$(px "$DOCK_BUTTON_MARGIN")
DOCK_ICON_MARGIN_PX=$(px "$DOCK_ICON_MARGIN")
# icon + (outline + button margin + icon margin) on both sides; dock.py
# builds its CSS from these same three numbers (via layout.json)
DOCK_WIDTH_PX=$((DOCK_ICON_PX + 2 * (DOCK_OUTLINE_PX + DOCK_BUTTON_MARGIN_PX + DOCK_ICON_MARGIN_PX)))

# i3's own gaps / borders, written the way i3 needs them (see i3_conf_px).
I3_GAP_INNER=$(i3_conf_px "$GAP_INNER_PX")
I3_GAP_INNER_REAL=$(i3_real_px "$I3_GAP_INNER")
# i3 puts inner + outer at a workspace edge, so the outer gap is what is
# left of WINDOW_MARGIN after the inner one -- normally negative. That is
# what makes a tiled window sit on the exact same margin as a "maximized"
# floating one (sizes.conf GAP_OUTER is the floor for it).
I3_GAP_OUTER=$(i3_conf_px $((WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)))
cat > "$HOME/.config/i3/scale.conf" <<EOF
# GENERATED per machine by ~/.config/rice/apply-theme.sh -- not in git
gaps inner $I3_GAP_INNER
gaps outer $I3_GAP_OUTER
default_border pixel $(i3_conf_px "$BORDER_PX")
default_floating_border pixel $(i3_conf_px "$FLOAT_BORDER_PX")
EOF

# LAYOUT="pills" (z0mbi3, ArchDotfiles bar14): six floating polybar islands
#   along the top edge. Their sizes are the bar's own design px x the
#   display scale x PILLS_SCALE (ArchDotfiles' BAR_SCALE: the islands stay a
#   bit slimmer than the text scale). Override-redirect like the dock
#   layout -- i3 would stack six dock clients as six rows -- so the strip is
#   reserved through gaps + layout.json here as well.
# The bar's own scale, snapped to 0.05 like ArchDotfiles' `scaled` does
# with BAR_SCALE; dpi = 96 x that scale.
PILLS_BAR_SCALE=$(awk -v a="$RICE_SCALE" -v b="$PILLS_SCALE" 'BEGIN {
  v = int(a * b / 0.05 + 0.5) * 0.05; if (v < 0.5) v = 0.5; printf "%g\n", v }')
pills_px() { scale_px "$1" "$PILLS_BAR_SCALE"; }
# text baseline offset: design px x bar scale + PILLS_TEXT_YSHIFT (whole px, negative = up)
pills_toff() { echo $(( $(pills_px "$1") + ${PILLS_TEXT_YSHIFT:-0} )); }
# fractional variant for font pixel sizes (pixelsize=7.5 stays fractional)
# rounded like ArchDotfiles' scale-conf: a whole number stays whole (9 ->
# 13 at x1.4), a decimal keeps one decimal (7.5 -> 10.5)
pills_fpx() { awk -v v="$1" -v s="$(awk -v a="$PILLS_BAR_SCALE" -v b="${PILLS_TEXT_SCALE:-1}" 'BEGIN { print a * b }')" 'BEGIN {
  r = v * s; if (v ~ /\./) printf "%.1f\n", int(r * 10 + 0.5) / 10; else printf "%d\n", int(r + 0.5) }'; }
PILLS_HEIGHT_PX=$(pills_px "$PILLS_HEIGHT")
PILLS_OFFSET_Y_PX=$(pills_px "$PILLS_OFFSET_Y")
PILLS_BORDER_PX=$(pills_px "$PILLS_BORDER")
PILLS_RADIUS_PX=$(pills_px "$PILLS_RADIUS")
# Font Awesome 6 Solid is "Font Awesome 6 Free Solid" in Debian/Kali's
# fonts-font-awesome but "Font Awesome 6 Free" (style Solid) in the official
# otf. A wrong family makes fontconfig fall back to DejaVu Sans, and polybar
# then drops every FA6-only icon (memory, palette, ...).
if [ -z "${PILLS_FA_FONT:-}" ]; then
  if fc-list "Font Awesome 6 Free Solid" family 2>/dev/null | grep -q .; then
    PILLS_FA_FONT="Font Awesome 6 Free Solid:style=Solid"
  else
    PILLS_FA_FONT="Font Awesome 6 Free:style=Solid"
  fi
fi
PILLS_DPI=$(awk -v s="$PILLS_BAR_SCALE" 'BEGIN { printf "%d\n", 96 * s + 0.5 }')

RESERVED_BOTTOM=0
RESERVED_LEFT=0
if [ -n "$ARCH_BAR" ]; then
  # ArchDotfiles bar: scaled like ArchDotfiles' `scaled` does it -- its own
  # scale-conf, every pixel size x the bar scale, dpi = 96 x that -- into
  # ~/.cache/rice/bars/active, which launch.sh runs. Built next to it and
  # swapped in whole: the running bars re-read their config on any change.
  ARCH_SRC="$HOME/.config/polybar/arch/$ARCH_BAR"
  ARCH_OUT="$HOME/.cache/rice/bars/active"
  ARCH_NEW="$ARCH_OUT.new.$$"
  mkdir -p "$ARCH_NEW"
  for f in config.ini modules.ini; do
    "$THEME_DIR/scale/scale-conf" polybar "$PILLS_BAR_SCALE" "$PILLS_DPI" "$ARCH_SRC" "$ARCH_OUT" \
      < "$ARCH_SRC/$f" > "$ARCH_NEW/$f"
  done
  echo "$ARCH_BAR" > "$ARCH_NEW/.bar"
  rm -rf "$ARCH_OUT.old"; [ -d "$ARCH_OUT" ] && mv "$ARCH_OUT" "$ARCH_OUT.old"
  mv "$ARCH_NEW" "$ARCH_OUT"; rm -rf "$ARCH_OUT.old"
  # what the bars cover: offset-y + height + top/bottom border, per edge
  read -r RESERVED_TOP RESERVED_BOTTOM RESERVED_LEFT < <(python3 "$HOME/.config/polybar/arch/geometry.py" "$ARCH_OUT/config.ini")
  RESERVED_RIGHT=0
  I3_LAYOUT_LINES="smart_gaps off
gaps top $(i3_conf_px $((RESERVED_TOP + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)
gaps bottom $(i3_conf_px $((RESERVED_BOTTOM + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)
gaps left $(i3_conf_px $((RESERVED_LEFT + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)"
elif [ "$LAYOUT" = "pills" ]; then
  # polybar draws border-size outside `height` (window = height + 2*border)
  RESERVED_TOP=$((PILLS_OFFSET_Y_PX + PILLS_HEIGHT_PX + 2 * PILLS_BORDER_PX))
  RESERVED_RIGHT=0
  I3_LAYOUT_LINES="smart_gaps off
gaps top $(i3_conf_px $((RESERVED_TOP + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)"
elif [ "$LAYOUT" = "dock" ]; then
  RESERVED_TOP=$((EDGE_GAP_PX + TOPBAR_HEIGHT_PX + 2 * TOPBAR_BORDER_PX))
  RESERVED_RIGHT=$((EDGE_GAP_PX + DOCK_WIDTH_PX))
  # i3 puts inner + outer gap at a workspace edge, hence "- inner" here.
  # smart_gaps has to go off: with it on, a lone tiled window gets no gaps
  # at all and would slide under the bar/dock.
  I3_LAYOUT_LINES="smart_gaps off
gaps top $(i3_conf_px $((RESERVED_TOP + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)
gaps right $(i3_conf_px $((RESERVED_RIGHT + WINDOW_MARGIN_PX - I3_GAP_INNER_REAL)) up)"
else
  RESERVED_TOP=$MAINBAR_HEIGHT_PX
  RESERVED_RIGHT=0
  I3_LAYOUT_LINES="# classic layout -- nothing to override"
fi
# dunst multiplies its whole geometry -- this offset included -- by its own
# `scale` (set to ours in the dunst section), so it gets design units: the
# reserved strips converted back, plus the margin.
DUNST_ORIGIN="${DUNST_ORIGIN:-top-right}"
case "$DUNST_ORIGIN" in
  *center) DUNST_OFFSET_X=0 ;;   # centered: no horizontal push
  *) DUNST_OFFSET_X=$(($(scale_div "$RESERVED_RIGHT") + NOTIFY_MARGIN_X)) ;;
esac
DUNST_OFFSET="(${DUNST_OFFSET_X}, $(($(scale_div "$RESERVED_TOP") + NOTIFY_MARGIN_Y)))"

cat > "$HOME/.config/i3/layout.conf" <<EOF
# GENERATED per machine by ~/.config/rice/apply-theme.sh -- not in git
$I3_LAYOUT_LINES
EOF

cat > "$THEME_DIR/layout.json" <<EOF
{
  "_comment": "GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand. Source of truth: ~/.config/rice/theme.conf",
  "layout": "$LAYOUT",
  "scale": $RICE_SCALE,
  "reserved": {"top": $RESERVED_TOP, "right": $RESERVED_RIGHT, "bottom": $RESERVED_BOTTOM, "left": $RESERVED_LEFT},
  "window_margin": $WINDOW_MARGIN_PX,
  "edge_gap": $EDGE_GAP_PX,
  "dock": {"width": $DOCK_WIDTH_PX, "icon_size": $DOCK_ICON_PX, "min_icon_size": $DOCK_MIN_ICON_PX,
           "outline": $DOCK_OUTLINE_PX, "button_margin": $DOCK_BUTTON_MARGIN_PX, "icon_margin": $DOCK_ICON_MARGIN_PX,
           "length": $DOCK_LENGTH},
  "colors": {
    "background": "$BACKGROUND", "background_alt": "$BACKGROUND_ALT",
    "foreground": "$FOREGROUND", "foreground_alt": "$FOREGROUND_ALT",
    "accent": "$ACCENT", "accent_alt": "$ACCENT_ALT",
    "border_active": "$BORDER_ACTIVE",
    "border_inactive": "$BORDER_INACTIVE", "urgent": "$URGENT"
  },
  "bar_transparency": $BAR_TRANSPARENCY
}
EOF

# ------------------------------------------------------------ polybar ----
# Written to a temp file and renamed into place: polybar runs with --reload
# and re-reads its config the moment one of these files changes -- a
# half-written layout.ini made it die with "The reference ${layout.dpi}
# does not exist" mid theme switch (seen switching purple/green/mono).
cat > "$HOME/.config/polybar/colors.ini.tmp" <<EOF
; GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand.
; Source of truth: ~/.config/rice/theme.conf
[colors]
background = #${BAR_ALPHA}${BG_NOHASH}
background-alt = #${BGALT_NOHASH}
foreground = ${FOREGROUND}
foreground-alt = ${FOREGROUND_ALT}
accent = ${ACCENT}
accent-alt = ${ACCENT_ALT}
border-active = ${BORDER_ACTIVE}
border-inactive = ${BORDER_INACTIVE}
urgent = ${URGENT}
; named palette (PAL_* in the preset, accent fallbacks otherwise) -- used
; by the pills bar (pills.ini), same names as ArchDotfiles' bars/colors.ini
bg = ${BACKGROUND}
bg-alt = ${BACKGROUND_ALT}
fg = ${FOREGROUND}
black = ${PAL_BLACK}
red = ${PAL_RED}
green = ${PAL_GREEN}
yellow = ${PAL_YELLOW}
blue = ${PAL_BLUE}
magenta = ${PAL_MAGENTA}
cyan = ${PAL_CYAN}
white = ${PAL_WHITE}
black-bright = ${PAL_BLACK_BRIGHT}
purple = ${PAL_PURPLE}
amber = ${PAL_AMBER}
pink = ${PAL_PINK}
orange = ${PAL_ORANGE}
indigo = ${PAL_INDIGO}
lime = ${PAL_LIME}
grey = ${PAL_GREY}
blue-gray = ${PAL_BLUE_GRAY}
blue-kali = ${PAL_BLUE_KALI}

; ArchDotfiles' bars/colors.ini, same section and key names -- the ported
; Arch bars (polybar/arch/barNN) read color.<name>. Values from the preset's
; PAL_* (Arch rices: their theme-config.bash), accent fallbacks otherwise.
[color]
bg = ${PAL_BAR_BG}
bg-alt = ${PAL_BG_ALT}
fg = ${FOREGROUND}
pill = ${PAL_PILL}
trans = ${PAL_TRANS}
black = ${PAL_BLACK}
red = ${PAL_RED}
green = ${PAL_GREEN}
yellow = ${PAL_YELLOW}
blue = ${PAL_BLUE}
magenta = ${PAL_MAGENTA}
cyan = ${PAL_CYAN}
white = ${PAL_WHITE}
black-bright = ${PAL_BLACK_BRIGHT}
red-bright = ${PAL_RED_BRIGHT}
green-bright = ${PAL_GREEN_BRIGHT}
yellow-bright = ${PAL_YELLOW_BRIGHT}
blue-bright = ${PAL_BLUE_BRIGHT}
magenta-bright = ${PAL_MAGENTA_BRIGHT}
cyan-bright = ${PAL_CYAN_BRIGHT}
white-bright = ${PAL_WHITE_BRIGHT}
purple = ${PAL_PURPLE}
pink = ${PAL_PINK}
lime = ${PAL_LIME}
amber = ${PAL_AMBER}
orange = ${PAL_ORANGE}
grey = ${PAL_GREY}
indigo = ${PAL_INDIGO}
blue-gray = ${PAL_BLUE_GRAY}
; the launcher color: Arch logo blue there, Kali blue here
blue-arch = ${PAL_BLUE_KALI}
EOF
mv -f "$HOME/.config/polybar/colors.ini.tmp" "$HOME/.config/polybar/colors.ini"

cat > "$HOME/.config/polybar/layout.ini.tmp" <<EOF
; GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand.
; Source of truth: ~/.config/rice/sizes.conf (+ the preset's overrides),
; times the display scale (${RICE_SCALE}) from ~/.config/rice/scale/autoscale.
; Every pixel size of both bars; launch.sh picks which bar to run.
[layout]
; text: point sizes follow this dpi, the px offset is scaled here.
; Both bars share these five slots -- polybar also falls back through them
; in order for glyphs a font does not have, which is what font-4 is for
; (CJK): dropping it turns Chinese in the bar into boxes.
dpi = ${RICE_DPI}
font-0 = "${BAR_FONT}:style=${BAR_FONT_STYLE}:size=${BAR_FONT_SIZE};$(px "$BAR_FONT_OFFSET")"
font-1 = "${BAR_ICON_FONT}:size=${BAR_ICON_FONT_SIZE};$(px "$BAR_ICON_FONT_OFFSET")"
font-2 = "${BAR_ICON_FONT}:size=${BAR_ICON_LG_FONT_SIZE};$(px "$BAR_ICON_LG_FONT_OFFSET")"
font-3 = "${BAR_FONT}:size=${BAR_GLYPH_FONT_SIZE};$(px "$BAR_GLYPH_FONT_OFFSET")"
font-4 = "${BAR_CJK_FONT}:size=${BAR_CJK_FONT_SIZE};$(px "$BAR_CJK_FONT_OFFSET")"
line-size = $(px "$BAR_LINE_SIZE")
tray-spacing = $(px "$TRAY_SPACING")px
; bar/mainbar (LAYOUT="classic")
mainbar-height = ${MAINBAR_HEIGHT_PX}
; bar/monobar (LAYOUT="dock") -- a centered island: width/offset-x are
; percentages of the screen, only offset-y is a pixel size.
monobar-width = ${TOPBAR_WIDTH}
monobar-offset-x = ${TOPBAR_OFFSET_X}
monobar-offset-y = ${EDGE_GAP_PX}
monobar-height = ${TOPBAR_HEIGHT_PX}
monobar-border = ${TOPBAR_BORDER_PX}
monobar-radius = $(px "$TOPBAR_RADIUS")
; bar/pills1..6 (LAYOUT="pills", ArchDotfiles bar14) -- widths/offset-x
; are bar14's own screen percentages (in pills.ini); everything in px here
; is bar14's design size x ${PILLS_BAR_SCALE} (display scale x PILLS_SCALE ${PILLS_SCALE}).
pills-dpi = ${PILLS_DPI}
pills-height = ${PILLS_HEIGHT_PX}
pills-offset-y = ${PILLS_OFFSET_Y_PX}
pills-radius = ${PILLS_RADIUS_PX}
pills-border = ${PILLS_BORDER_PX}
pills-tray-spacing = $(pills_px 5)px
; bar14's fonts. "size=" is in points and follows pills-dpi; "pixelsize="
; and the ";N" offsets are pixels and are scaled here. Material Design
; glyphs come from the Nerd Font (same codepoints as bar14's "Material
; Design Icons Desktop"); Font Awesome 6 Solid draws the rest, and the
; fallback slot every island ends with catches anything still missing.
pills-font-mdi-lg = "${PILLS_ICON_FONT}:size=14;$(pills_px 3)"
pills-font-mdi = "${PILLS_ICON_FONT}:size=12;$(pills_px 3)"
pills-font-mdi-b = "${PILLS_ICON_FONT}:size=12;$(pills_px 2)"
; bar14 has ;3 -- one px higher here: its icons sat ~1px below the
; island center next to the text (measured at x1.6)
pills-font-fa = "${PILLS_FA_FONT}:size=10;$(pills_px 2.5)"
pills-font-fallback = "${PILLS_LOGO_FONT:-JetBrainsMono Nerd Font Propo}:size=10;$(pills_px 3)"
pills-font-logo = "${PILLS_LOGO_FONT:-JetBrainsMono Nerd Font Propo}:size=14;$(pills_px 3)"
pills-font-text = "${PILLS_TEXT_FONT}:style=Regular:pixelsize=$(pills_fpx 8);$(pills_toff 2)"
pills-font-bold = "${PILLS_TEXT_FONT}:style=Bold:pixelsize=$(pills_fpx 8);$(pills_toff 2)"
pills-font-bold-sm = "${PILLS_TEXT_FONT}:style=Bold:pixelsize=$(pills_fpx 7.5);$(pills_toff 2)"
pills-font-bold-sm3 = "${PILLS_TEXT_FONT}:style=Bold:pixelsize=$(pills_fpx 7.5);$(pills_toff 3)"
pills-font-bold-lg = "${PILLS_TEXT_FONT}:style=Bold:pixelsize=$(pills_fpx 9);$(pills_toff 3)"
; bar14 has ;2 -- the clock digits sat ~3px above the island center
pills-font-clock = "${PILLS_CLOCK_FONT}:pixelsize=$(pills_fpx "${PILLS_CLOCK_SIZE:-9}");$(pills_px "${PILLS_CLOCK_OFFSET:-4}")"
; same size as the island's text (bold-sm3): the IME label matches "12" etc.
pills-font-cjk = "${PILLS_CJK_FONT}:style=Bold:pixelsize=$(pills_fpx 7.5);$(pills_toff 3)"
EOF
mv -f "$HOME/.config/polybar/layout.ini.tmp" "$HOME/.config/polybar/layout.ini"

# -------------------------------------------------------------- rofi -----
cat > "$HOME/.config/rofi/colors.rasi" <<EOF
/* GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand. */
/* Source of truth: ~/.config/rice/theme.conf */
* {
    bg:        rgba($((16#${BG_NOHASH:0:2})), $((16#${BG_NOHASH:2:2})), $((16#${BG_NOHASH:4:2})), 100%);
    bg-trans:  rgba($((16#${BG_NOHASH:0:2})), $((16#${BG_NOHASH:2:2})), $((16#${BG_NOHASH:4:2})), ${MENU_TRANSPARENCY});
    bg-alt:    ${BACKGROUND_ALT};
    fg:        ${FOREGROUND};
    fg-alt:    ${FOREGROUND_ALT};
    accent:    ${ACCENT};
    accent-alt: ${ACCENT_ALT};
    border-active: ${BORDER_ACTIVE};
    urgent:    ${URGENT};
}
EOF

# Text size only: rofi does not read Xft.dpi by itself (rofi 1.7.5), and the
# theme's own sizes are all in em, i.e. relative to this text.
cat > "$HOME/.config/rofi/scale.rasi" <<EOF
/* GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand. */
/* Display scale ${RICE_SCALE} from ~/.config/rice/scale/autoscale. */
configuration {
    dpi: ${RICE_DPI};
}
EOF

# -------------------------------------------------------------- kitty ----
# Unlike dunst/picom/rofi/polybar, this repo does not ship a kitty config
# dir for the installer to symlink -- without this, `set -e` aborted here
# and left the tmux/dunst/picom files below ungenerated.
mkdir -p "$HOME/.config/kitty"
cat > "$HOME/.config/kitty/colors.conf" <<EOF
# GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand.
# Source of truth: ~/.config/rice/theme.conf
background            ${TERM_BACKGROUND}
foreground             ${TERM_FOREGROUND}
background_opacity    ${TERMINAL_TRANSPARENCY}
cursor                ${ACCENT}
cursor_text_color     ${TERM_BACKGROUND}
selection_background  ${ACCENT}
selection_foreground  ${TERM_BACKGROUND}
url_color             ${ACCENT}
active_border_color   ${BORDER_ACTIVE}
inactive_border_color ${BORDER_INACTIVE}
bell_border_color     ${URGENT}
tab_bar_background     ${TERM_BACKGROUND}
active_tab_background  ${BACKGROUND_ALT}
active_tab_foreground  ${ACCENT}
inactive_tab_background ${TERM_BACKGROUND}
inactive_tab_foreground ${FOREGROUND_ALT}

EOF
if [ -n "$PAL_SET" ]; then
  # the preset ships a real 16-color palette (z0mbi3: Decay) -- use it as is
  cat >> "$HOME/.config/kitty/colors.conf" <<EOF

# 16-color palette (the preset's PAL_* colors)
color0  ${PAL_BLACK}
color8  ${PAL_BLACK_BRIGHT}
color1  ${PAL_RED}
color9  ${PAL_RED_BRIGHT}
color2  ${PAL_GREEN}
color10 ${PAL_GREEN_BRIGHT}
color3  ${PAL_YELLOW}
color11 ${PAL_YELLOW_BRIGHT}
color4  ${PAL_BLUE}
color12 ${PAL_BLUE_BRIGHT}
color5  ${PAL_MAGENTA}
color13 ${PAL_MAGENTA_BRIGHT}
color6  ${PAL_CYAN}
color14 ${PAL_CYAN_BRIGHT}
color7  ${PAL_WHITE}
color15 ${PAL_WHITE_BRIGHT}
EOF
else
  cat >> "$HOME/.config/kitty/colors.conf" <<EOF

# 16-color palette
color0  ${BACKGROUND_ALT}
color8  ${FOREGROUND_ALT}
color1  ${URGENT}
color9  ${URGENT}
color2  ${ACCENT_ALT}
color10 ${ACCENT_ALT}
color3  ${TERMINAL_COLOR3:-#E3C878}
color11 ${TERMINAL_COLOR3:-#E3C878}
color4  ${ACCENT}
color12 ${ACCENT}
color5  ${TERMINAL_COLOR5:-#B48EAD}
color13 ${TERMINAL_COLOR5:-#B48EAD}
color6  ${ACCENT}
color14 ${ACCENT}
color7  ${FOREGROUND}
color15 #FFFFFF
EOF
fi

# ---------------------------------------------------- fastfetch dragon ----
# The Kali dragon fastfetch shows (kitty graphics) in the theme's main
# color: the white dragon-mono.png's alpha mask filled with ACCENT (or the
# preset's DRAGON_COLOR) into ~/.cache/rice/dragon.png, which the zsh
# fastfetch wrapper (terminal/zsh/fastfetch-dragon.zsh) shows.
DRAGON_BASE="$HOME/.config/fastfetch/dragon-mono.png"
if [ -f "$DRAGON_BASE" ] && command -v convert >/dev/null 2>&1; then
    mkdir -p "$HOME/.cache/rice"
    # + transparent space under it: 20 cell rows tall instead of 18, the
    # height of fastfetch's info (see ROWS in dragon-kgp.py)
    read -r DRAGON_W DRAGON_H < <(identify -format '%w %h\n' "$DRAGON_BASE")
    convert "$DRAGON_BASE" -fill "${DRAGON_COLOR:-$ACCENT}" -colorize 100 \
        -background none -gravity north -extent "${DRAGON_W}x$((DRAGON_H * 20 / 18))" "$HOME/.cache/rice/dragon.png.tmp" \
        && mv -f "$HOME/.cache/rice/dragon.png.tmp" "$HOME/.cache/rice/dragon.png"
    # ... and recolor the dragons already on screen: every open kitty gets
    # the new image under the same id (terminal/fastfetch/dragon-kgp.py)
    if [ -f "$HOME/.config/fastfetch/dragon-kgp.py" ]; then
        python3 "$HOME/.config/fastfetch/dragon-kgp.py" placeholder
        python3 "$HOME/.config/fastfetch/dragon-kgp.py" refresh
    fi
fi

# ------------------------------------------------------- tmux style ----
# Presets pick a tmux status look with TERMINAL_STYLE ("classic" = the
# purple/green powerline segments, "mono" = plain white text). tmux's status
# script reads this one word itself every refresh (see switch-theme.sh).
TERMINAL_STYLE="${TERMINAL_STYLE:-classic}"
echo "$TERMINAL_STYLE" > "$THEME_DIR/terminal-style"

# tmux status bar surface: classic keeps its black strip, mono drops every
# background so only the white status text is left. Sourced by ~/.tmux.conf.
if [ "$TERMINAL_STYLE" = "mono" ]; then
    # text color: optional TERMINAL_TEXT_COLOR (z0mbi3: ArchDotfiles'
    # colour39), white otherwise. ~/.tmux_status.sh's mono line uses it too.
    TMUX_STATUS_STYLE="bg=default,fg=${TERMINAL_TEXT_COLOR:-white}"
else
    TMUX_STATUS_STYLE="bg=black,fg=white"
fi
cat > "$THEME_DIR/tmux-theme.conf" <<EOF
# GENERATED by ~/.config/rice/apply-theme.sh -- do not edit by hand.
set -g status-style ${TMUX_STATUS_STYLE}
EOF

# -------------------------------------------------------------- dunst ----
sed \
  -e "s/@@BACKGROUND@@/${BG_NOHASH}/g" \
  -e "s/@@FOREGROUND@@/${FG_NOHASH}/g" \
  -e "s/@@ACCENT@@/${ACCENT_NOHASH}/g" \
  -e "s/@@ACCENT_ALT@@/${ACCENTALT_NOHASH}/g" \
  -e "s/@@BORDER_INACTIVE@@/${BORDERINACT_NOHASH}/g" \
  -e "s/@@URGENT@@/${URGENT_NOHASH}/g" \
  -e "s/@@TRANSPARENCY_PCT@@/${DUNST_TRANSPARENCY_PCT}/g" \
  -e "s/@@OFFSET@@/${DUNST_OFFSET}/g" \
  -e "s/@@ORIGIN@@/${DUNST_ORIGIN}/g" \
  -e "s/@@SCALE@@/${RICE_SCALE}/g" \
  "$THEME_DIR/dunstrc.template" > "$HOME/.config/dunst/dunstrc"

# -------------------------------------------------------------- picom ----
# Full repaints for the pills layout -- see use-damage in picom.conf.template
PICOM_USE_DAMAGE=true
[ "$LAYOUT" = "pills" ] && PICOM_USE_DAMAGE=false
TRANSPARENCY_PCT=$(awk -v t="$MENU_TRANSPARENCY" 'BEGIN{printf "%d", (t*100)+0.5}')
BAR_TRANSPARENCY_PCT=$(awk -v t="$BAR_TRANSPARENCY" 'BEGIN{printf "%d", (t*100)+0.5}')
sed \
  -e "s/@@TRANSPARENCY_PCT@@/${TRANSPARENCY_PCT}/g" \
  -e "s/@@BAR_TRANSPARENCY_PCT@@/${BAR_TRANSPARENCY_PCT}/g" \
  -e "s/@@MENU_OPACITY@@/${MENU_TRANSPARENCY}/g" \
  -e "s/@@USE_DAMAGE@@/${PICOM_USE_DAMAGE}/g" \
  -e "s/@@BAR_OPACITY@@/${BAR_TRANSPARENCY}/g" \
  -e "s/@@CORNER_RADIUS@@/$(px "$CORNER_RADIUS")/g" \
  -e "s/@@SHADOW_RADIUS@@/$(px "$SHADOW_RADIUS")/g" \
  -e "s/@@SHADOW_OFFSET@@/$(px "$SHADOW_OFFSET")/g" \
  "$THEME_DIR/picom.conf.template" > "$HOME/.config/picom/picom.conf"

# ---------------------------------------------- firefox & startup-page ---
FF_COLORS_CSS=$(cat <<EOF
/** Style and colors generated by ~/.config/rice/apply-theme.sh **/

:root {
    --z0mbi3-bg: ${BACKGROUND};
    --z0mbi3-fg: ${FOREGROUND};
    --z0mbi3-accent-color: ${ACCENT};
    --z0mbi3-accent-color-inactive: ${BACKGROUND_ALT};
    --z0mbi3-black: ${BACKGROUND};
    --z0mbi3-red: ${URGENT};
    --z0mbi3-green: ${ACCENT_ALT};
    --z0mbi3-yellow: ${TERMINAL_COLOR3:-#E3C878};
    --z0mbi3-blue: ${ACCENT};
    --z0mbi3-magenta: ${ACCENT};
    --z0mbi3-cyan: ${ACCENT_ALT};
    --z0mbi3-white: ${FOREGROUND};
}
EOF
)
if [ -d "$THEME_DIR/firefox/chrome" ]; then
  printf '%s\n' "$FF_COLORS_CSS" > "$THEME_DIR/firefox/chrome/Colors.css"
fi
for ff_base in "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox"; do
  [ -d "$ff_base" ] || continue
  for ff_prof in "$ff_base"/*.default*; do
    [ -d "$ff_prof/chrome" ] || continue
    printf '%s\n' "$FF_COLORS_CSS" > "$ff_prof/chrome/Colors.css"
  done
done

for sp_dir in "$HOME/.local/share/startup-page" "$THEME_DIR/startup-page"; do
  [ -d "$sp_dir" ] || continue
  cat > "$sp_dir/colors.css" <<EOF
/** Style and colors generated by ~/.config/rice/apply-theme.sh **/

:root {
  /* Font Size */
  --fg-primary: 12vh; /* Time and Greetings */
  --fg-secondary: 3vh; /* Greetings and Weather widget */
  --fg-date: 8vh; /* Date */
  --fg-list: 2vh; /* Links List */
  --icon: 3vh; /* Icon Size */

  /* Fonts Color */
  --fg: ${FOREGROUND}; /* Foreground color */
  --sfg: ${BACKGROUND}; /* Secondary Foreground color */

  /* Light Colors  */
  --accent: ${ACCENT}; /* Hover color */
  --background: ${BACKGROUND}; /* Background color */
  --cards: ${BACKGROUND_ALT}; /* Cards color */

  /* Image background  */
  --imgbg: url(assets/background.jpg); /* Image URL */
  --imgcol: linear-gradient(
    rgba(255, 255, 255, 0.7),
    rgba(255, 255, 255, 0.7)
  ); /* Filter color */
}

.darktheme {
  /* Dark Colors  */
  --accent: ${ACCENT}; /* Hover color */
  --background: ${BACKGROUND}; /* Background color */
  --cards: ${BACKGROUND_ALT}; /* Cards color */

  /* Fonts Color */
  --fg: ${FOREGROUND}; /* Foreground color */
  --sfg: ${BACKGROUND}; /* Secondary Foreground color */

  /* Image background  */
  --imgcol: linear-gradient(
    rgba(0, 0, 0, 0.85),
    rgba(0, 0, 0, 0.85)
  ); /* Filter color */
}
EOF
done

echo "Theme applied. Reload i3 (Mod+Shift+c) and restart polybar/picom/dunst to see changes."
