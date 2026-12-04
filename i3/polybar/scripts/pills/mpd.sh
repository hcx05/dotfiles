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

# Only the song module says "No Music"; the controls stay empty, or the
# island shows it twice
offline() {
    [ "${1:-song}" = song ] && echo "%{F${grey:-#6b7489}}${MUSIC} No Music%{F-}" || echo ""
    exit 0
}
command -v mpc >/dev/null 2>&1 || offline "${1:-song}"
status=$(mpc status 2>/dev/null) || offline "${1:-song}"
# internal/mpd hides both modules while the queue is empty
# ("Hiding module since queue is empty"), so print nothing then.
[ -n "$(mpc playlist 2>/dev/null | head -n1)" ] || { echo ""; exit 0; }

case "${1:-song}" in
    song)
        # label-song "%title% - %artist%" the way internal/mpd fills it: an
        # untagged file shows its path as title and "untitled" as artist
        title=$(mpc current -f '[%title%]|[%file%]' 2>/dev/null)
        artist=$(mpc current -f '%artist%' 2>/dev/null); artist=${artist:-untitled}
        song="$title - $artist"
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
