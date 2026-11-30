#!/usr/bin/env bash
# Music modules of the pills bar (bar14's internal/mpd "mpd" + "mpd_control"),
# as scripts on top of `mpc`:
#   mpd.sh song      "[ title - artist ]" (25 chars max, like label-song-maxlen)
#   mpd.sh control   prev / play-pause / next buttons
# Not polybar's internal/mpd because with no mpd running, polybar 3.7.1
# (Kali) segfaulted on about one launch in twenty with the two internal/mpd
# modules bar14 has -- the whole music island then just was not there.
# With mpc missing or mpd not running both print bar14's " No Music".
colors_ini="$HOME/.config/polybar/colors.ini"
col() { awk -F' *= *' -v k="$1" '$1 == k { print $2; exit }' "$colors_ini" 2>/dev/null; }
grey=$(col grey); lime=$(col lime); blue=$(col blue)
MUSIC=""

offline() { echo "%{F${grey:-#6b7489}}${MUSIC} No Music%{F-}"; exit 0; }
command -v mpc >/dev/null 2>&1 || offline
status=$(mpc status 2>/dev/null) || offline

case "${1:-song}" in
    song)
        song=$(mpc current -f '[%title%[ - %artist%]]|[%file%]' 2>/dev/null)
        [ ${#song} -gt 25 ] && song="${song:0:22}..."
        echo "%{F#9ece6a}[%{F-} ${song} %{F#9ece6a}]%{F-}"
        ;;
    control)
        if printf '%s\n' "$status" | grep -q '^\[playing\]'; then
            toggle=""      # pause
        else
            toggle=""      # play
        fi
        echo "%{A1:mpc -q prev:}%{F${blue:-#86aaec}}%{T2} %{T-}%{F-}%{A}%{A1:mpc -q toggle:}%{F${lime:-#b3d191}} %{T2}${toggle} %{T-}%{F-}%{A}%{A1:mpc -q next:}%{F${blue:-#86aaec}} %{T2}%{T-}%{F-}%{A}"
        ;;
esac
