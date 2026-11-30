#!/usr/bin/env python3
"""Layout indicator of the pills bar -- i3 counterpart of ArchDotfiles'
bspwm `Layout` script / bar14 `layout` module (same Material Design icons).

    layout.sh           tail mode for polybar: print the icon of the
                        focused window's layout, redraw on i3 events
    layout.sh next      cycle the focused container's layout
    layout.sh prev      ... backwards

i3 layouts -> bar14 icons:
    splith   view_column            (bspwm "even")
    splitv   page_layout_header     (bspwm "rwide")
    stacked  page_layout_footer     (bspwm "wide")
    tabbed   window_maximize        (bspwm "monocle")
    floating view_dashboard         (bspwm "tiled", its default)
"""
import subprocess
import sys
import time

import i3ipc

ICONS = {
    "splith": chr(0xF056D),
    "splitv": chr(0xF06FC),
    "stacked": chr(0xF06FB),
    "tabbed": chr(0xF05AF),
    "floating": chr(0xF056E),
}
ORDER = ["splith", "splitv", "stacking", "tabbed"]


def current(i3):
    focused = i3.get_tree().find_focused()
    if focused is None:
        return "floating"
    if focused.type == "workspace":
        return focused.layout if focused.layout in ICONS else "floating"
    if focused.floating in ("auto_on", "user_on"):
        return "floating"
    parent = focused.parent
    return parent.layout if parent is not None and parent.layout in ICONS else "splith"


def icon(i3):
    return ICONS.get(current(i3), ICONS["floating"])


def cycle(step):
    order = ORDER if step > 0 else list(reversed(ORDER))
    subprocess.run(["i3-msg", "-q", "layout", "toggle", *order], check=False)


def tail():
    # Polled (twice a second, printing only on change) instead of event
    # driven: i3 sends no event when a layout changes -- neither for the
    # `layout toggle` this script's own click runs nor for $mod+s/w/e.
    last = None
    i3 = None
    while True:
        try:
            if i3 is None:
                i3 = i3ipc.Connection(auto_reconnect=False)
            now = icon(i3)
            if now != last:
                print(now, flush=True)
                last = now
        except BrokenPipeError:
            sys.exit(0)
        except Exception:
            i3 = None          # i3 restarting: reconnect on the next round
        time.sleep(0.5)


if __name__ == "__main__":
    arg = sys.argv[1] if len(sys.argv) > 1 else ""
    if arg == "next":
        cycle(1)
    elif arg == "prev":
        cycle(-1)
    else:
        tail()
