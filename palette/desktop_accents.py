#!/usr/bin/env -S python3 -IB
# SPDX-License-Identifier: GPL-3.0-or-later
"""Writes the Niri window border and the GTK accents of a palette.

    desktop_accents.py <out-dir>                      every curated palette and mode
    desktop_accents.py <out-dir> --palette-json FILE  the wallpaper palette

Each variant gets <palette>-<mode>.kdl, .gtk3.css and .gtk4.css.
"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from lucent_color import (BLACK, CURATED, MODES, WHITE, load_palette, luminance, mix,  # noqa: E402
                          write_text)

# The default palette keeps its own two gradients: (from, to).
SKY = {"day": ("#6DB3DC", "#2A78A8"), "night": ("#D9EEFB", "#4E7F9F")}
DIMMED = {"day": "80", "night": "66"}


def with_luminance(colour, goal):
    """Lighten or darken a colour until it reaches the given luminance."""
    toward = WHITE if luminance(colour) < goal else BLACK
    low, high = 0.0, 1.0
    for _ in range(20):
        middle = (low + high) / 2
        if (luminance(mix(colour, toward, middle)) < goal) == (toward == WHITE):
            low = middle
        else:
            high = middle
    return mix(colour, toward, high)


def border(palette, mode, accent):
    start, end = SKY[mode]
    if palette != "clear-sky":
        start = with_luminance(accent, luminance(SKY["day"][0])) if mode == "day" else mix(accent, WHITE, 0.80)
        end = mix(accent, BLACK, 0.28 if mode == "day" else 0.40)
    return (
        "layout {\n    focus-ring {\n        width 2\n"
        f'        active-gradient from="{start}" to="{end}"\n'
        f'        inactive-gradient from="{start}{DIMMED[mode]}" to="{end}{DIMMED[mode]}"\n'
        "    }\n}\n")


def gtk(mode, accent):
    """(GTK 3, GTK 4): the block lucent-mode keeps inside the user's gtk.css."""
    # White text on the fill needs 4.5:1; accent text needs it on the window.
    fill = with_luminance(accent, 0.15)
    text = with_luminance(accent, 0.09 if mode == "day" else 0.50)
    head, foot = "/* lucent-mode: start */\n", "/* lucent-mode: end */\n"
    colours = (f"@define-color accent_bg_color {fill};\n@define-color accent_fg_color {WHITE};\n"
               f"@define-color accent_color {text};\n")
    widgets = (f"@define-color theme_selected_bg_color {fill};\n@define-color theme_selected_fg_color {WHITE};\n"
               f"@define-color link_color {text};\n@define-color link_visited_color {mix(text, fill, 0.35)};\n\n"
               "selection {\n  background-color: @theme_selected_bg_color;\n  color: @theme_selected_fg_color;\n}\n"
               "button.suggested-action {\n  background-image: none;\n  background-color: @theme_selected_bg_color;\n"
               f"  color: @theme_selected_fg_color;\n  border-color: {mix(fill, BLACK, 0.25)};\n}}\n"
               f"button.suggested-action:hover {{\n  background-color: {mix(fill, BLACK, 0.15)};\n}}\n")
    return head + colours + widgets + foot, head + colours + foot


def generate(out, palette, mode, accent):
    out.mkdir(parents=True, exist_ok=True)
    gtk3, gtk4 = gtk(mode, accent)
    for suffix, text in (("kdl", border(palette, mode, accent)), ("gtk3.css", gtk3), ("gtk4.css", gtk4)):
        write_text(out / f"{palette}-{mode}.{suffix}", text)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lucent window border and GTK accents.")
    parser.add_argument("out", type=Path)
    parser.add_argument("--palette-json", help="JSON from extract_palette.py")
    args = parser.parse_args(argv)
    try:
        if args.palette_json:
            mode, base, _ = load_palette(args.palette_json)
            generate(args.out, "wallpaper", mode, base[3])
        else:
            for palette, pair in CURATED.items():
                for mode, base in zip(MODES, pair):
                    generate(args.out, palette, mode, base[3])
    except (OSError, ValueError) as error:
        print(f"desktop_accents: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
