#!/usr/bin/env bash
# Updates count of the pills bar -- Kali/apt counterpart of bar14's pacman
# "Updates" module (ArchDotfiles bin/Updates + ~/.cache/Updates.txt).
#   updates.sh            print the number of upgradable packages (from the
#                         apt lists the last `apt update` fetched)
#   updates.sh --upgrade  open a terminal that runs apt update + full-upgrade
#                         (bar14: OpenApps --checkupdates)
if [ "${1:-}" = "--upgrade" ]; then
    exec kitty --title "System Update" sh -c \
        'sudo apt update && sudo apt full-upgrade; printf "\nPress Enter to close"; read -r _'
fi
n=$(apt list --upgradable 2>/dev/null | grep -c '/')
echo "${n:-0}"
