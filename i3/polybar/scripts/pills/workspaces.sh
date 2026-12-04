#!/usr/bin/env python3
"""Workspace pill of the pills bar (LAYOUT="pills", ArchDotfiles bar14).

i3 port of bar14's `internal/bspwm` module: the same icons and colors,
one icon per workspace, always showing 1-6 like bar14's six bspwm desktops
(plus any higher-numbered workspace that currently exists):
    focused   U+F0BAF  yellow
    occupied  U+F02A0  blue        (urgent: same icon, blue -- as bar14)
    empty     U+F044A  black-bright
Click an icon to go there. Polybar runs this as a tail script; it redraws
on every i3 workspace/window event and reconnects if i3 restarts.
"""
import configparser
import os
import sys
import time

import i3ipc

SLOTS = [str(n) for n in range(1, 7)]
ICON_FOCUSED, ICON_OCCUPIED, ICON_EMPTY = chr(0xF0BAF), chr(0xF02A0), chr(0xF044A)
COLORS_INI = os.path.expanduser("~/.config/polybar/colors.ini")
MONITOR = os.environ.get("MONITOR", "")


def colors():
    cp = configparser.ConfigParser(interpolation=None)
    try:
        cp.read(COLORS_INI)
        c = cp["colors"]
        return c.get("yellow", "#ecd3a0"), c.get("blue", "#86aaec"), c.get("black-bright", "#3d414f")
    except Exception:
        return "#ecd3a0", "#86aaec", "#3d414f"


def occupied_names(i3):
    names = set()
    for ws in i3.get_tree().workspaces():
        if ws.name != "__i3_scratch" and ws.leaves():
            names.add(ws.name)
    return names


def render(i3):
    yellow, blue, empty_c = colors()
    workspaces = i3.get_workspaces()
    # pin-workspaces: show the workspace focused/visible on THIS bar's output
    mine = [w for w in workspaces if not MONITOR or w.output == MONITOR]
    focused = next((w.name for w in mine if w.visible), None)
    if focused is None:
        focused = next((w.name for w in workspaces if w.focused), "1")
    urgent = {w.name for w in workspaces if w.urgent}
    occupied = occupied_names(i3)

    slots = list(SLOTS)
    extra = {w.name for w in mine} | occupied
    for name in sorted(extra, key=lambda n: (0, int(n)) if n.isdigit() else (1, n)):
        if name not in slots:
            slots.append(name)

    out = []
    for name in slots:
        if name == focused:
            color, icon = yellow, ICON_FOCUSED
        elif name in occupied or name in urgent:
            color, icon = blue, ICON_OCCUPIED
        else:
            color, icon = empty_c, ICON_EMPTY
        cmd = f"i3-msg -q workspace number {name}" if name.isdigit() else f"i3-msg -q workspace {name}"
        # bar14: label-*-padding = 1 around the label, and label-focused is
        # " <icon>" (one more space). The spaces are font-0 (text) spaces and
        # the icon falls through to font-1 (Material Design Icons) -- no %{T}
        # here, MDI spaces are wider than bar14's.
        label = f" {icon}" if name == focused else icon
        out.append(f"%{{A1:{cmd}:}}%{{F{color}}} {label} %{{F-}}%{{A}}")
    print("".join(out), flush=True)


def main():
    while True:
        try:
            i3 = i3ipc.Connection(auto_reconnect=False)
            render(i3)
            handler = lambda conn, _e: render(conn)
            i3.on(i3ipc.Event.WORKSPACE, handler)
            i3.on(i3ipc.Event.WINDOW_NEW, handler)
            i3.on(i3ipc.Event.WINDOW_CLOSE, handler)
            i3.on(i3ipc.Event.WINDOW_MOVE, handler)
            i3.on(i3ipc.Event.WINDOW_URGENT, handler)
            i3.main()
        except (BrokenPipeError, KeyboardInterrupt):
            sys.exit(0)
        except Exception:
            pass
        time.sleep(1)


if __name__ == "__main__":
    main()
