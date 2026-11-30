#!/usr/bin/env bash
# Kills any running polybar and (re)launches the top bar on every connected
# monitor -- mainbar for the classic layout (purple/green), monobar for the
# "dock" layout (mono, theme.conf LAYOUT="dock"). Also (re)starts or stops
# the right-side app dock to match, since this is the one script i3 re-runs
# (exec_always) on every reload -- including the reload switch-theme.sh does.

source "$HOME/.config/rice/theme.conf" 2>/dev/null
# Export fresh Qt / Java display-scale env vars so apps launched from
# polybar's quicklaunch or the dock (burpsuite, zap, wireshark, ...) pick
# up the current scale even after a mid-session screen change.
if [ -r "$HOME/.config/rice/scale/scale-lib.sh" ]; then
    # shellcheck source=../rice/scale/scale-lib.sh
    . "$HOME/.config/rice/scale/scale-lib.sh"
    export_scale_env
fi
# bar-selector.sh ($mod+Shift+t) overrides the theme's own LAYOUT -- see the
# matching comment in ~/.config/rice/apply-theme.sh. Must be kept in sync:
# this script decides which bar binary to launch, apply-theme.sh decides the
# reserved screen space/gaps for it.
BARSTYLE_OVERRIDE_FILE="$HOME/.config/rice/.barstyle"
if [ -s "$BARSTYLE_OVERRIDE_FILE" ]; then
    LAYOUT="$(tr -d ' \t\n\r' < "$BARSTYLE_OVERRIDE_FILE")"
fi
BARS=mainbar
[ "${LAYOUT:-classic}" = "dock" ] && BARS=monobar
# LAYOUT="pills" (z0mbi3, ArchDotfiles bar14): six islands, see pills.ini
[ "${LAYOUT:-classic}" = "pills" ] && BARS="pills1 pills2 pills3 pills4 pills5 pills6"

# The pills bar's network / battery modules need device names that bar14
# hand-edits in its system.ini -- detect them here instead: the interface of
# the default route (else the first non-loopback one) and the first battery
# / mains adapter.
PILLS_NET_IFACE=$(ip route show default 2>/dev/null | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')
[ -n "$PILLS_NET_IFACE" ] || PILLS_NET_IFACE=$(ls /sys/class/net 2>/dev/null | grep -vx lo | head -n1)
PILLS_BATTERY=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT')
PILLS_ADAPTER=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 -E '^(AC|ADP|ACAD)')
export PILLS_NET_IFACE="${PILLS_NET_IFACE:-eth0}" PILLS_BATTERY="${PILLS_BATTERY:-BAT0}" PILLS_ADAPTER="${PILLS_ADAPTER:-AC}"

# Re-send the kill on every wait iteration, not just once: when this runs
# from switch-theme.sh, apply-theme.sh has just rewritten colors.ini/
# layout.ini, so each `polybar --reload` bar is re-exec'ing itself in place
# (same PID) right as the first killall lands -- that SIGTERM gets dropped,
# the bar comes back up, and a one-shot killall left this loop waiting
# forever (reproduced with i3 4.23 / polybar 3.7.1).
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.5; killall -q polybar; done

for BAR in $BARS; do
    if type "xrandr" >/dev/null 2>&1; then
        for m in $(polybar --list-monitors | cut -d: -f1); do
            MONITOR=$m setsid nohup polybar --reload "$BAR" -c ~/.config/polybar/config.ini >/tmp/polybar-"$m"-"$BAR".log 2>&1 < /dev/null &
        done
    else
        setsid nohup polybar --reload "$BAR" -c ~/.config/polybar/config.ini >/tmp/polybar-"$BAR".log 2>&1 < /dev/null &
    fi
done

DOCK="$HOME/.config/rice/dock/dock.py"
# only python3 processes -- not a shell/grep that merely mentions dock.py
dock_pids() {
    for p in $(pgrep -u "$UID" -f "python3 $DOCK"); do
        case "$(cat "/proc/$p/comm" 2>/dev/null)" in python3*) echo "$p" ;; esac
    done
}
pids=$(dock_pids)
[ -n "$pids" ] && kill $pids 2>/dev/null
for _ in $(seq 1 20); do
    [ -z "$(dock_pids)" ] && break
    sleep 0.1
done
if [ "${LAYOUT:-classic}" = "dock" ]; then
    setsid nohup python3 "$DOCK" >/tmp/rice-dock.log 2>&1 < /dev/null &
fi
