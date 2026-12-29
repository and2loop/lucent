#!/usr/bin/env -S python3 -IB
# SPDX-License-Identifier: GPL-3.0-or-later
"""Generates the AB glass wlogout menu, in English or Spanish.

    generate_wlogout.py <out-dir> [--palette NAME] [--mode day|night] [--lang en|es]
    generate_wlogout.py <out-dir> --all [--lang en|es]
    generate_wlogout.py <out-dir> --palette-json FILE [--lang en|es]

Writes <out-dir>/layout and <out-dir>/style.css; with --all, one directory
<out-dir>/<palette>-<mode>/ per curated variant.
"""
import argparse
import json
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "palette"))

from lucent_color import (BLACK, CURATED, MODES, ORBS, WHITE, load_palette, mix,  # noqa: E402
                          reach, rgb, write_text)

# (label and icon name, key, default command)
ENTRIES = (
    ("lock", "l", "lucent-lock"),
    ("logout", "e", "niri msg action quit --skip-confirmation"),
    ("sleep", "s", "systemctl suspend"),
    ("restart", "r", "systemctl reboot"),
    ("shutdown", "p", "systemctl poweroff"),
)
TEXTS = {
    "en": ("Lock", "Log out", "Sleep", "Restart", "Shut down"),
    "es": ("Bloquear", "Cerrar sesión", "Suspender", "Reiniciar", "Apagar"),
}
# Power keeps its own hue in every palette.
RUBY = {"day": "#D12F3F", "night": "#FF685C"}
AMBER = {"day": "#C27400", "night": "#FFC442"}
BUTTON_ALPHA = 0.92
# Icon and disc are centred on the same point, a little above the middle of the card.
CENTRE = 0.42


def at(size):
    """background-position of a square whose centre is at CENTRE of the height."""
    return f"center calc({CENTRE:.0%} - {size * (0.5 - CENTRE):.1f}px)"


def rgba(colour, alpha):
    return "rgba({}, {}, {}, {:.2f})".format(*rgb(colour), alpha)


def colours(base, mode, orb=None):
    """Every colour of the menu, clamped to WCAG AA. orb: body of the start orb."""
    night = mode == "night"
    top, middle, bottom, accent, ink = base
    end = WHITE if night else BLACK
    if night:
        gel = [mix(top, WHITE, 0.13), mix(top, WHITE, 0.07), top, mix(top, WHITE, 0.04)]
        hover = [mix(c, accent, 0.22) for c in gel]
    else:
        gel = [WHITE, mix(WHITE, middle, 0.45), mix(middle, accent, 0.04), mix(WHITE, middle, 0.60)]
        hover = [mix(c, accent, 0.12) for c in gel]
    # What can show through the buttons, at worst.
    seen = [mix(behind, c, BUTTON_ALPHA) for behind in (WHITE, BLACK) for c in [*gel, *hover]]
    text = reach(mix(ink, end, 0.94 if night else 0.70), end, seen, 4.6)
    border = reach(mix(accent, text, 0.35 if night else 0.44), end, gel, 3.05)
    focus = reach(accent, end, gel, 3.05)

    def disc(colour):
        """Dark enough to carry the white glyph."""
        return reach(colour, BLACK, [WHITE], 3.1)

    primary = disc(orb or accent)
    return {"window": bottom if night else middle, "window_alpha": 0.62 if night else 0.55,
            "gel": gel, "hover": hover, "text": text, "border": border, "focus": focus,
            "orbs": {"lock": primary, "logout": primary, "sleep": primary,
                     "restart": disc(AMBER[mode]), "shutdown": disc(RUBY[mode])}}


def glass(stops):
    """48/52 split: the upper half of the gel ends in a sharp light change."""
    return "linear-gradient(to bottom, {} 0%, {} 48%, {} 52%, {} 100%)".format(
        *(rgba(c, BUTTON_ALPHA) for c in stops))


def style(t, icons):
    def icon(name):
        path = f"{icons}/{name}.svg".replace("\\", "\\\\").replace('"', '\\"')
        return f'image(url("{path}"))'

    rules = [f"""/* SPDX-License-Identifier: GPL-3.0-or-later */
* {{
    background-image: none;
    box-shadow: none;
    text-shadow: none;
    transition: none;
}}

window {{
    background-color: {rgba(t["window"], t["window_alpha"])};
}}

button {{
    margin: 10px;
    min-width: 150px;
    /* wlogout sets the label at the bottom; this brings it closer to the icon. */
    padding: 0 8px 28px;
    border: 1px solid {t["border"]};
    border-radius: 28px;
    color: {t["text"]};
    font-size: 16px;
    font-weight: 600;
    background-color: transparent;
    background-repeat: no-repeat;
    outline-style: none;
}}
"""]
    for name, _, _ in ENTRIES:
        orb = t["orbs"][name]
        disc = f"radial-gradient(circle closest-side, {orb} 0%, {orb} 96%, transparent 100%)"
        # GTK focuses the first card at once and leaves it focused when the pointer is
        # on another. Only the focused one lights up; under the pointer, the disc grows.
        for selector, stops, size in ((f"#{name}", t["gel"], 76), (f"#{name}:hover", t["gel"], 88),
                                      (f"#{name}:focus", t["hover"], 76),
                                      (f"#{name}:focus:hover, #{name}:active", t["hover"], 88)):
            rules.append(f"""{selector} {{
    background-image: {icon(name)}, {disc}, {glass(stops)};
    background-size: 40px 40px, {size}px {size}px, 100% 100%;
    background-position: {at(40)}, {at(size)}, center;
}}
""")
    rules.append(f"""button:focus {{
    border-color: {t["focus"]};
    box-shadow: inset 0 0 0 2px {t["focus"]};
}}
""")
    return "\n".join(rules)


def layout(lang, commands):
    """wlogout reads a sequence of JSON objects, one per button."""
    return "".join(
        json.dumps({"label": name, "action": commands.get(name, command), "text": text, "keybind": key},
                   ensure_ascii=False) + "\n"
        for (name, key, command), text in zip(ENTRIES, TEXTS[lang]))


def icon_directory(option):
    """--icons-dir as given, else $LUCENT_SHARE_DIR, else next to this script."""
    if option:
        found = Path(option)
    elif os.environ.get("LUCENT_SHARE_DIR"):
        found = Path(os.environ["LUCENT_SHARE_DIR"]) / "wlogout" / "icons"
    else:
        found = Path(__file__).resolve().parent / "icons"
    return found


def generate(out, base, orb, mode, lang, icons, commands):
    out.mkdir(parents=True, exist_ok=True)
    # A relative icon directory is relative to the style sheet.
    missing = [n for n, _, _ in ENTRIES if not (out / icons / f"{n}.svg").is_file()]
    if missing:
        raise ValueError(f"icons not found in {icons}: {', '.join(missing)}")
    write_text(out / "style.css", style(colours(base, mode, orb), icons.as_posix()))
    write_text(out / "layout", layout(lang, commands))


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lucent AB glass menu for wlogout.")
    parser.add_argument("out", type=Path)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--palette", choices=list(CURATED), default="clear-sky")
    source.add_argument("--palette-json", help="JSON from extract_palette.py; it fixes the mode")
    source.add_argument("--all", action="store_true", help="every curated palette and mode")
    parser.add_argument("--mode", choices=MODES, default="day")
    parser.add_argument("--lang", choices=list(TEXTS), default="en")
    parser.add_argument("--icons-dir", help="directory with the five SVG icons")
    for name, _, command in ENTRIES:
        parser.add_argument(f"--{name}-command", default=command, help=f"default: {command}")
    args = parser.parse_args(argv)
    commands = {name: getattr(args, f"{name}_command") for name, _, _ in ENTRIES}
    icons = icon_directory(args.icons_dir)
    try:
        if args.all:
            for palette, pair in CURATED.items():
                for mode, base, orb in zip(MODES, pair, ORBS[palette]):
                    generate(args.out / f"{palette}-{mode}", base, orb, mode, args.lang, icons, commands)
        else:
            if args.palette_json:
                mode, base, orb = load_palette(args.palette_json)
            else:
                mode, index = args.mode, MODES.index(args.mode)
                base, orb = CURATED[args.palette][index], ORBS[args.palette][index]
            generate(args.out, base, orb, mode, args.lang, icons, commands)
    except (OSError, ValueError) as error:
        print(f"generate_wlogout: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
