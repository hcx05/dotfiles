#!/usr/bin/env python3
"""Screen edges an (already scaled) ArchDotfiles bar config covers.

    geometry.py CONFIG.ini   ->   "<top> <bottom> <left>"   (px)

For every [bar/*]: offset-y + height + its top and bottom border (polybar
draws border-size outside `height`), counted at the top or, with
`bottom = true`, at the bottom. The rows of a vertical sidebar (bar18:
[bar/side-*]) count at the left as offset-x + width + side borders. apply-theme.sh turns this into i3 gaps
and layout.json's reserved area -- the bars are override-redirect, so i3
reserves nothing for them by itself.
"""
import re
import sys


def num(v, default=0.0):
    if v is None:
        return default
    v = v.strip().strip('"')
    m = re.match(r"^(-?[0-9.]+)(px)?$", v)
    if m:
        return float(m.group(1))
    m = re.match(r"^[0-9.]+%:?(-?[0-9.]+)?", v)     # "100%" / "100%:-16"
    return default


def main():
    text = open(sys.argv[1], encoding="utf-8").read()
    top = bottom = left = 0.0
    for m in re.finditer(r"^\[bar/[^\]]+\]\n(.*?)(?=^\[|\Z)", text, re.M | re.S):
        kv = {}
        for line in m.group(1).splitlines():
            s = line.strip()
            if s and s[0] not in ";#" and "=" in s:
                k, _, v = s.partition("=")
                kv[k.strip()] = v.strip()
        bs = num(kv.get("border-size"))
        bt = num(kv.get("border-top-size"), bs)
        bb = num(kv.get("border-bottom-size"), bs)
        bl = num(kv.get("border-left-size"), bs)
        br = num(kv.get("border-right-size"), bs)
        height, width = kv.get("height", "0"), kv.get("width", "100%")
        name = m.group(0).split("]", 1)[0][5:]
        if name.startswith("side") or ("%" in height and "%" not in width):   # vertical sidebar
            left = max(left, num(kv.get("offset-x")) + num(width) + bl + br)
            continue
        extent = num(kv.get("offset-y")) + num(height) + bt + bb
        if kv.get("bottom", "false").strip().lower() == "true":
            bottom = max(bottom, extent)
        else:
            top = max(top, extent)
    print(int(round(top)), int(round(bottom)), int(round(left)))


if __name__ == "__main__":
    main()
