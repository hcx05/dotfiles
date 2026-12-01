#!/usr/bin/env bash
# Music island of bar02 (andrea) -- its eww widget used MediaControl
# (playerctl/mpd) for "title / artist" and prev / play-pause / next; this
# is the same on top of mpd (mpc), like the pills bar's music modules.
#   music.sh song [MAX]   "title · artist" (MAX chars, default 24)
#   music.sh controls     prev / toggle / next buttons (%{T7} / %{T8} glyphs)
case "${1:-song}" in
    song)
        max="${2:-24}"
        if ! cur=$(mpc current -f '%title%|%artist%|%file%' 2>/dev/null) || [ -z "$cur" ]; then
            echo "Nothing playing"; exit 0
        fi
        IFS='|' read -r title artist file <<< "$cur"
        [ -n "$title" ] || title="${file##*/}"
        s="$title${artist:+ · $artist}"
        [ ${#s} -gt "$max" ] && s="${s:0:$((max - 1))}…"
        echo "$s"
        ;;
    controls)
        if mpc status 2>/dev/null | grep -q '^\[playing\]'; then t=$'\U000F03E4'; else t=$'\U000F040A'; fi
        printf '%%{A1:mpc -q prev:}%%{T8}%s%%{T-}%%{A} %%{A1:mpc -q toggle:}%%{T7}%s%%{T-}%%{A} %%{A1:mpc -q next:}%%{T8}%s%%{T-}%%{A}\n' \
            $'\U000F04AE' "$t" $'\U000F04AD'
        ;;
esac
