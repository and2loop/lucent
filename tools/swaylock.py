# SPDX-License-Identifier: GPL-3.0-or-later
"""Write one swaylock configuration per palette and mode from the shell's Theme.qml.

Usage: swaylock.py <Theme.qml> <output dir> <font> <day wallpaper> <night wallpaper>.
The build fails if a token is renamed or changes shape.
"""
import re
import sys

themeName, dirName, fontName, wallpaper_day, wallpaper_night = sys.argv[1:]
qml = open(themeName, encoding="utf-8").read()
HEX = r'"(#[0-9A-Fa-f]{6})"'

def find_hex(pattern):
    m = re.search(pattern, qml)
    if not m:
        sys.exit(f"swaylock.py: {pattern!r} not found in Theme.qml")
    return m

def per_mode(label):
    m = find_hex(rf"readonly property color {label}: night \? {HEX} : {HEX}")
    return {"night": m[1], "day": m[2]}

def mix(a, b, t):
    x, y = ([int(c[i : i + 2], 16) for i in (1, 3, 5)] for c in (a, b))
    return "#" + "".join(f"{round(p + (q - p) * t):02X}" for p, q in zip(x, y))

def luminance(c):
    lin = []
    for i in (1, 3, 5):
        v = int(c[i : i + 2], 16) / 255
        lin.append(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4)
    return 0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]

def crisp(c):
    t = 0.0
    while luminance(mix(c, "#000000", t)) > 0.17:
        t += 0.02
    return mix(c, "#000000", t).lstrip("#")

semantic = {n: per_mode(n) for n in ("sunAmber", "coral", "coralText", "amberText", "lockscreenBackdrop")}
m = find_hex(rf"color text: mix\(_p\[4\], night \? {HEX} : {HEX}, night \? ([0-9.]+) : ([0-9.]+)\)")
base_text = {"night": (m[1], float(m[3])), "day": (m[2], float(m[4]))}

palettes = re.findall(rf'"([a-z-]+)":\s*\[\[{", ".join([HEX] * 5)}\], \[{", ".join([HEX] * 5)}\]\]', qml)
if len(palettes) != 5:
    sys.exit(f"swaylock.py: expected 5 palettes, found {len(palettes)}")

for label, *palettes in palettes:
    for mode, p in (("day", palettes[:5]), ("night", palettes[5:])):
        s = {k: v[mode].lstrip("#") for k, v in semantic.items()}
        middle, accent = p[1].lstrip("#"), p[3].lstrip("#")
        text = mix(p[4], *base_text[mode]).lstrip("#")
        ring = {"accent": accent, "coral": s["coral"], "sunAmber": s["sunAmber"]}
        if mode == "day":
            ring = {k: crisp("#" + v) for k, v in ring.items()}
        lines = [
            f"image={wallpaper_night if mode == 'night' else wallpaper_day}",
            "scaling=fill",
            f"color={s['lockscreenBackdrop']}",
            f"font={fontName}",
            "font-size=22",
            "indicator-idle-visible",
            "indicator-radius=92",
            "indicator-thickness=6",
            "show-failed-attempts",
            "ignore-empty-password",
            "hide-keyboard-layout",
            f"ring-color={ring['accent']}",
            f"ring-ver-color={ring['accent']}",
            f"ring-clear-color={ring['accent']}",
            f"ring-wrong-color={ring['coral']}",
            f"ring-caps-lock-color={ring['sunAmber']}",
            f"key-hl-color={text}",
            f"caps-lock-key-hl-color={text}",
            f"bs-hl-color={s['coral']}",
            f"caps-lock-bs-hl-color={s['coral']}",
            f"inside-color={middle}D9",
            f"inside-ver-color={middle}F0",
            f"inside-clear-color={middle}D9",
            f"inside-wrong-color={middle}F0",
            f"inside-caps-lock-color={middle}D9",
            *([f"line-{e}color={text}" for e in ("", "clear-", "ver-", "wrong-", "caps-lock-")] if mode == "day"
              else ["line-uses-inside"]),
            "separator-color=00000000",
            f"text-color={text}",
            f"text-ver-color={text}",
            f"text-clear-color={text}",
            f"text-wrong-color={s['coralText']}",
            f"text-caps-lock-color={s['amberText']}",
        ]
        with open(f"{dirName}/{label}-{mode}.conf", "w", encoding="utf-8") as f:
            f.write("\n".join(lines) + "\n")
