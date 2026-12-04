#!/usr/bin/env python3
"""The fastfetch dragon as a kitty image that can be recolored in place.

fastfetch's own "kitty-icat" logo sends a new image with a random id each
time, so a dragon already on screen keeps its color forever. Here the
dragon is always image id DRAGON_ID, shown through kitty's Unicode
placeholders: fastfetch prints placeholder characters as its logo
("file-raw"), and kitty draws whatever image currently has that id in
those cells. Re-sending the image under the same id redraws every dragon
in every open kitty window -- that is what a theme switch does.

    dragon-kgp.py show          send the image to this terminal (tmux-wrapped
                                inside tmux) -- the zsh fastfetch wrapper
                                runs this right before fastfetch
    dragon-kgp.py placeholder   write the placeholder text fastfetch prints
                                (~/.cache/rice/dragon.placeholder)
    dragon-kgp.py refresh       re-send the image to every running kitty
                                (apply-theme.sh, after recoloring it)

The image is ~/.cache/rice/dragon.png (apply-theme.sh recolors it to the
theme's ACCENT). Kitty graphics protocol / Unicode placeholders:
https://sw.kovidgoyal.net/kitty/graphics-protocol/#unicode-placeholders
"""
import base64
import os
import sys

DRAGON = os.path.expanduser("~/.cache/rice/dragon.png")
PLACEHOLDER = os.path.expanduser("~/.cache/rice/dragon.placeholder")
DRAGON_ID = 0x2A7F31          # 24 bits: encoded as the placeholders' fg color
# 34 x 20 cells: the dragon's 34 x 18 (config.jsonc's logo size) plus two
# transparent rows under it (apply-theme.sh pads the PNG to match), so the
# logo is as tall as fastfetch's info. fastfetch pads each logo line to the
# widest one by counting code points -- 3 per placeholder cell -- so every
# logo row must be a placeholder row: a plain blank row got padded to
# column 105 and threw the 2nd row of color blocks to the right.
COLS, ROWS = 34, 20

# kitty's rowcolumn-diacritics.txt, first 34: diacritic N = row / column N
DIACRITICS = [0x0305, 0x030D, 0x030E, 0x0310, 0x0312, 0x033D, 0x033E, 0x033F,
              0x0346, 0x034A, 0x034B, 0x034C, 0x0350, 0x0351, 0x0352, 0x0357,
              0x035B, 0x0363, 0x0364, 0x0365, 0x0366, 0x0367, 0x0368, 0x0369,
              0x036A, 0x036B, 0x036C, 0x036D, 0x036E, 0x036F, 0x0483, 0x0484,
              0x0485, 0x0486]


def transmit(tmux=False):
    """APC sequence(s): transmit the PNG as DRAGON_ID and (re)create its
    virtual placement (U=1) of COLS x ROWS cells."""
    data = base64.standard_b64encode(open(DRAGON, "rb").read())
    chunks = [data[i:i + 4096] for i in range(0, len(data), 4096)] or [b""]
    out = []
    for n, chunk in enumerate(chunks):
        more = 1 if n < len(chunks) - 1 else 0
        ctrl = (f"a=T,U=1,f=100,i={DRAGON_ID},c={COLS},r={ROWS},q=2,m={more}"
                if n == 0 else f"m={more}")
        apc = b"\x1b_G" + ctrl.encode() + b";" + chunk + b"\x1b\\"
        if tmux:   # tmux passthrough: DCS tmux; <ESC doubled> ST
            apc = b"\x1bPtmux;" + apc.replace(b"\x1b", b"\x1b\x1b") + b"\x1b\\"
        out.append(apc)
    return b"".join(out)


def placeholder_text():
    r, g, b = (DRAGON_ID >> 16) & 255, (DRAGON_ID >> 8) & 255, DRAGON_ID & 255
    lines = []
    for row in range(ROWS):
        cells = "".join("\U0010EEEE" + chr(DIACRITICS[row]) + chr(DIACRITICS[col])
                        for col in range(COLS))
        lines.append(f"\x1b[38;2;{r};{g};{b}m{cells}\x1b[39m")
    return "\n".join(lines) + "\n"


def kitty_ttys():
    """The terminal (pty) of every kitty window: the tty of each direct
    child of a kitty process (a shell, or a tmux client -- writing there
    still goes straight to kitty, past tmux)."""
    kitties = set()
    procs = []
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            with open(f"/proc/{pid}/stat") as f:
                stat = f.read()
            comm = stat[stat.index("(") + 1:stat.rindex(")")]
            ppid = int(stat[stat.rindex(")") + 2:].split()[1])
        except (OSError, ValueError):
            continue
        if comm == "kitty":
            kitties.add(int(pid))
        procs.append((int(pid), ppid))
    ttys = set()
    for pid, ppid in procs:
        if ppid in kitties:
            try:
                tty = os.readlink(f"/proc/{pid}/fd/0")
            except OSError:
                continue
            if tty.startswith("/dev/pts/"):
                ttys.add(tty)
    return sorted(ttys)


def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "show":
        if os.path.exists(DRAGON):
            sys.stdout.buffer.write(transmit(tmux=bool(os.environ.get("TMUX"))))
            sys.stdout.buffer.flush()
    elif cmd == "placeholder":
        os.makedirs(os.path.dirname(PLACEHOLDER), exist_ok=True)
        tmp = PLACEHOLDER + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write(placeholder_text())
        os.replace(tmp, PLACEHOLDER)
    elif cmd == "refresh":
        if not os.path.exists(DRAGON):
            return
        seq = transmit(tmux=False)
        for tty in kitty_ttys():
            try:
                fd = os.open(tty, os.O_WRONLY | os.O_NOCTTY)
                try:
                    view = memoryview(seq)
                    while view:              # a pty takes it in pieces
                        view = view[os.write(fd, view):]
                finally:
                    os.close(fd)
            except OSError:
                pass
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
