#!/usr/bin/env python3
"""polybar's internal/bspwm module, for i3 -- the workspace module of the
ArchDotfiles bars (bar01..bar18, gh0stzk's) ported to this rice.

    workspaces.py CONFIG MODULE           desktops   (format = <label-state>)
    workspaces.py CONFIG MODULE --mode    node mode  (format = <label-mode>)
    workspaces.py CONFIG MODULE --slot N  desktop N only (bar18's vertical
                                          sidebar: one polybar per desktop)

CONFIG is the bar's (scaled) polybar .ini that holds [module/MODULE] -- the
converted module keeps all of bspwm's label keys, and this script reads
them from there and draws exactly what internal/bspwm would:

  label-focused / -occupied / -urgent / -empty  (+ -foreground, -background,
  -underline, -overline, -padding, -font), the tokens %name% / %icon% /
  %index%, ws-icon-N = name;icon and ws-icon-default, label-separator (+ its
  -padding / -foreground / -background).
  --mode: label-tiled / -monocle / -floating / -fullscreen / ... picked
  from the focused i3 container.

Desktops are 1..6 like ArchDotfiles' bspwmrc on one monitor (MonitorSetup:
`bspc monitor -d 1 2 3 4 5 6`), plus any other workspace that exists.
Paddings are spaces like polybar's unitless padding. Clicking a desktop
focuses it; scrolling is done by the module's own scroll-up/-down.
"""
import os
import re
import sys
import time

import i3ipc

SLOTS = [str(n) for n in range(1, 7)]
COLORS_INI = os.path.expanduser("~/.config/polybar/colors.ini")


class Ini:
    """polybar-style ini: `key = value` per line, indentation ignored (not
    configparser's continuation lines), later keys win, ; / # comments."""

    def __init__(self, paths):
        self.d = {}
        for p in paths:
            sec = None
            try:
                lines = open(p, encoding="utf-8").read().splitlines()
            except OSError:
                continue
            for line in lines:
                s = line.strip()
                if not s or s[0] in ";#":
                    continue
                m = re.match(r"^\[(.+)\]$", s)
                if m:
                    sec = m.group(1)
                    self.d.setdefault(sec, {})
                elif sec is not None and "=" in s:
                    k, _, v = s.partition("=")
                    self.d[sec][k.strip()] = v.strip()

    def has_option(self, sec, key):
        return key in self.d.get(sec, {})

    def get(self, sec, key):
        return self.d[sec][key]

    def items(self, sec):
        return self.d.get(sec, {}).items()


def load(path):
    # colors come from colors.ini ([color], written by apply-theme.sh)
    return Ini([COLORS_INI, path])


def resolve(cp, value, depth=0):
    """${section.key} / ${color.x} references, like polybar does."""
    if value is None or depth > 5:
        return value

    def rep(m):
        ref = m.group(1)
        sec, _, key = ref.partition(".")
        sec = sec if sec != "root" else "bar"
        fallback = None
        if ":" in key:
            key, _, fallback = key.partition(":")
        if cp.has_option(sec, key):
            return resolve(cp, cp.get(sec, key), depth + 1)
        return fallback or ""
    return re.sub(r"\$\{([^}]+)\}", rep, value)


def unquote(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] == '"':
        return v[1:-1]
    return v


class Style:
    def __init__(self, cp, sec, key):
        def g(suffix):
            k = key + suffix
            if cp.has_option(sec, k):
                return unquote(resolve(cp, cp.get(sec, k)))
            return None
        self.text = g("")
        self.fg, self.bg = g("-foreground"), g("-background")
        self.ul, self.ol = g("-underline"), g("-overline")
        self.font = g("-font")
        pad = g("-padding")
        self.pl = g("-padding-left") or pad or "0"
        self.pr = g("-padding-right") or pad or "0"

    def render(self, text):
        def spaces(p):
            try:
                return " " * int(float(re.sub(r"[a-z]+$", "", p)))
            except ValueError:
                return ""
        s = spaces(self.pl) + text + spaces(self.pr)
        if self.font:
            s = "%{T" + self.font + "}" + s + "%{T-}"
        if self.ul:
            s = "%{u" + self.ul + "}%{+u}" + s + "%{-u}"
        if self.ol:
            s = "%{o" + self.ol + "}%{+o}" + s + "%{-o}"
        if self.bg:
            s = "%{B" + self.bg + "}" + s + "%{B-}"
        if self.fg:
            s = "%{F" + self.fg + "}" + s + "%{F-}"
        return s


def icons(cp, sec):
    out, default = {}, None
    for k, v in cp.items(sec):
        if k.startswith("ws-icon-") and k != "ws-icon-default":
            name, _, icon = unquote(v).partition(";")
            out[name] = icon
        elif k == "ws-icon-default":
            default = unquote(v)
    return out, default


def occupied_names(i3):
    return {ws.name for ws in i3.get_tree().workspaces()
            if ws.name != "__i3_scratch" and ws.leaves()}


SLOT = None   # --slot N: draw desktop N only


def render_state(i3, cp, sec):
    st = {k: Style(cp, sec, "label-" + k) for k in ("focused", "occupied", "urgent", "empty")}
    sep = Style(cp, sec, "label-separator")
    icon_map, icon_default = icons(cp, sec)
    monitor = os.environ.get("MONITOR", "")
    workspaces = i3.get_workspaces()
    mine = [w for w in workspaces if not monitor or w.output == monitor]
    focused = next((w.name for w in mine if w.visible), None) or \
        next((w.name for w in workspaces if w.focused), "1")
    urgent = {w.name for w in workspaces if w.urgent}
    occupied = occupied_names(i3)
    slots = list(SLOTS)
    for name in sorted({w.name for w in mine} | occupied,
                       key=lambda n: (0, int(n)) if n.isdigit() else (1, n)):
        if name not in slots:
            slots.append(name)
    if SLOT is not None:
        slots = [SLOT]
    parts = []
    for idx, name in enumerate(slots, 1):
        if name == focused:
            s = st["focused"]
        elif name in urgent:
            s = st["urgent"]
        elif name in occupied:
            s = st["occupied"]
        else:
            s = st["empty"]
        text = s.text if s.text is not None else "%name%"
        text = (text.replace("%name%", name).replace("%index%", str(idx))
                .replace("%icon%", icon_map.get(name, icon_default or name)))
        cmd = f"i3-msg -q workspace number {name}" if name.isdigit() else f"i3-msg -q workspace {name}"
        parts.append("%{A1:" + cmd + ":}" + s.render(text) + "%{A}")
    joiner = sep.render(sep.text) if sep.text else ""
    return joiner.join(parts)


def render_mode(i3, cp, sec):
    tree = i3.get_tree()
    f = tree.find_focused()
    keys = []
    if f is not None and f.type != "workspace":
        parent = f.parent
        layout = parent.layout if parent is not None else "splith"
        keys.append("monocle" if layout in ("tabbed", "stacked") else "tiled")
        if f.fullscreen_mode:
            keys.append("fullscreen")
        elif f.floating in ("auto_on", "user_on"):
            keys.append("floating")
        if getattr(f, "sticky", False):
            keys.append("sticky")
    else:
        keys.append("tiled")
    out = []
    for k in keys:
        s = Style(cp, sec, "label-" + k)
        if s.text:
            out.append(s.render(s.text))
    return "".join(out)


def main():
    if len(sys.argv) < 3:
        sys.exit("usage: workspaces.py CONFIG MODULE [--mode]")
    cp = load(sys.argv[1])
    sec = "module/" + sys.argv[2]
    mode = "--mode" in sys.argv[3:]
    global SLOT
    if "--slot" in sys.argv[3:]:
        SLOT = sys.argv[sys.argv.index("--slot") + 1]
    render = render_mode if mode else render_state
    last = None
    while True:
        try:
            i3 = i3ipc.Connection(auto_reconnect=False)

            def draw(conn, _e=None):
                nonlocal last
                line = render(conn, cp, sec)
                if line != last:
                    print(line, flush=True)
                    last = line
            draw(i3)
            for ev in (i3ipc.Event.WORKSPACE, i3ipc.Event.WINDOW):
                i3.on(ev, draw)
            if mode:
                i3.on(i3ipc.Event.BINDING, draw)
            i3.main()
        except (BrokenPipeError, KeyboardInterrupt):
            sys.exit(0)
        except Exception:
            pass
        time.sleep(1)


if __name__ == "__main__":
    main()
