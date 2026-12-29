# SPDX-License-Identifier: GPL-3.0-or-later
"""Colour helpers and the curated Lucent palettes, shared by palette/, kvantum/
and wlogout/. Pure standard library."""
import json
from pathlib import Path

WHITE, BLACK = "#FFFFFF", "#000000"
MODES = ("day", "night")
# Base colours of every palette, in this order.
TOKENS = ("up", "middle", "down", "accent", "ink")

# (day, night), equal to `palettes` in shell/Theme.qml; test_extract_palette.py compares them.
CURATED = {
    "clear-sky": (("#F5FCFF", "#D8F3FF", "#9FE0FA", "#0094EA", "#041B2B"),
                  ("#082234", "#051624", "#072234", "#35D0FF", "#F4FBFF")),
    "lagoon": (("#F7FFFF", "#DAF4F8", "#96DBE8", "#00B2D6", "#04202B"),
               ("#082432", "#051824", "#04121C", "#35D0EC", "#F0FDFF")),
    "meadow": (("#FDFFFB", "#E3F4FA", "#A8DCF0", "#6CBF1F", "#071E28"),
               ("#09242E", "#061922", "#05131A", "#8EDB3C", "#F2FCF5")),
    "aurora": (("#F8FFFD", "#DDF4F2", "#A2DAE0", "#14B8A0", "#05201E"),
               ("#072528", "#051822", "#05101E", "#4FE0B8", "#F0FDF9")),
    "nebula": (("#FCFBFF", "#E8ECFF", "#BECBF6", "#6F7DFF", "#101635"),
               ("#141736", "#0D1028", "#080B1E", "#A79BFF", "#F4F3FF")),
}
# Body of the start orb, (day, night): `paletteOrbs` in shell/Theme.qml.
ORBS = {
    "clear-sky": ("#0094EA", "#35D0FF"),
    "lagoon": ("#00A9BE", "#2FE3E8"),
    "meadow": ("#5CAD1A", "#8EDB3C"),
    "aurora": ("#3CC9A4", "#8CF7D2"),
    "nebula": ("#9A6CF2", "#B9A4FF"),
}


def rgb(color):
    return tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))


def hex_color(channels):
    return "#%02X%02X%02X" % tuple(min(255, max(0, round(c))) for c in channels)


def mix(a, b, t):
    """Linear sRGB blend; t is the share of b."""
    return hex_color(x + (y - x) * t for x, y in zip(rgb(a), rgb(b)))


def linear(channel):
    c = channel / 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def luminance(color):
    r, g, b = (linear(c) for c in rgb(color))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    high, low = sorted((luminance(a), luminance(b)), reverse=True)
    return (high + 0.05) / (low + 0.05)


def reach(color, toward, backgrounds, ratio):
    """Smallest blend of color into toward that meets ratio on every background."""
    for step in range(101):
        candidate = mix(color, toward, step / 100)
        if all(contrast(candidate, b) >= ratio for b in backgrounds):
            return candidate
    raise ValueError(f"cannot reach {ratio}:1 from {color} on {backgrounds}")


def ink_on(background):
    """White when it is readable on the background, black otherwise."""
    return WHITE if contrast(WHITE, background) >= 4.5 else BLACK


def load_palette(path):
    """(mode, base colours, orb) of a JSON written by extract_palette.py."""
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    try:
        mode, colours = data["mode"], [*(data["kvantum"][key] for key in TOKENS), data["orbStops"][0]]
        if mode not in MODES or any(hex_color(rgb(c)) != c.upper() for c in colours):
            raise ValueError
    except (KeyError, IndexError, TypeError, ValueError, AttributeError) as error:
        raise ValueError(f"{path}: not a Lucent palette JSON") from error
    *base, orb = (c.upper() for c in colours)
    return mode, tuple(base), orb


def write_text(path, text):
    """Replaces the file in one step: a running program never reads half of it."""
    temporary = path.with_name(f".{path.name}.tmp")
    temporary.write_text(text, encoding="utf-8")
    temporary.replace(path)
