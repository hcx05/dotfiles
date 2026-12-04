#!/usr/bin/env bash
# Music button of the pills bar (bar14: OpenApps --player / --music).
# Opens ncmpcpp for the mpd the two music modules next to it follow.
if command -v ncmpcpp >/dev/null 2>&1; then
    exec kitty --class ncmpcpp --title Music ncmpcpp
fi
notify-send "Music" "Install mpd + ncmpcpp to use the music modules (sudo apt install mpd ncmpcpp)" 2>/dev/null
