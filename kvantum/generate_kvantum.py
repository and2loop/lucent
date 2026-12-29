#!/usr/bin/env -S python3 -IB
# SPDX-License-Identifier: GPL-3.0-or-later
"""Generates the AB glass Kvantum themes used by Dolphin.

    generate_kvantum.py <out-dir> [--palette NAME]... [--palette-json FILE]... [--dynamic-only]

Writes <out-dir>/LucentAB-<palette>-<day|night>[-opaque]/ (kvconfig and SVG) and,
for each glass theme, the matching KDE colour scheme <out-dir>/<name>.colors.
A --palette-json file from palette/extract_palette.py adds the "wallpaper" palette.
"""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "palette"))

from lucent_color import (BLACK, CURATED, MODES, WHITE, contrast, load_palette, mix,  # noqa: E402
                          reach, rgb, write_text)

PREFIX = "LucentAB"
# Lightest Day wallpaper and darkest Night wallpaper, once blurred by the compositor.
LIGHT_BACKDROP, DARK_BACKDROP = "#E1E8EC", "#0A2850"
STATES = ("normal", "focused", "pressed", "toggled")


def settings(night):
    """Shares taken from the shell theme: text ink, border ink, glass opacity."""
    return {"text": 0.94 if night else 0.70, "border": 0.35 if night else 0.44,
            "opacity": 0.66 if night else 0.64}


# ---------------------------------------------------------------- SVG

class Svg:
    """A Kvantum SVG: nine-slice pieces that Kvantum finds by id and stretches."""

    def __init__(self):
        self.definitions, self.pieces, self.x = [], [], 0

    def paint(self, colour, y0, height):
        """colour: (hex, alpha), or a sequence of them for a vertical gradient."""
        if isinstance(colour[0], str):
            return f'fill="{colour[0]}" fill-opacity="{colour[1]:.3f}"'
        name = f"g{len(self.definitions)}"
        stops = "".join(f'<stop offset="{i / (len(colour) - 1):.3f}" stop-color="{c}" stop-opacity="{a:.3f}"/>'
                        for i, (c, a) in enumerate(colour))
        self.definitions.append(f'<linearGradient id="{name}" gradientUnits="userSpaceOnUse" x1="0" y1="{y0}" '
                                f'x2="0" y2="{y0 + height}">{stops}</linearGradient>')
        return f'fill="url(#{name})"'

    def piece(self, name, width, height, shapes):
        """shapes: (path, colour) pairs. The invisible rectangle fixes the size."""
        x = self.x
        self.x += width + 4
        body = f'<rect x="0" y="0" width="{width}" height="{height}" fill="#000000" fill-opacity="0"/>'
        body += "".join(f'<path d="{d}" {self.paint(c, 0, height)}/>' for d, c in shapes)
        self.pieces.append(f'<g id="{name}" transform="translate({x},0)">{body}</g>')

    def frame(self, name, r, top, middle_a, middle_b, bottom, edge, g=1):
        """Rounded rectangle: corner radius r, g px edge and a 48/52 fill."""
        upper, lower = (top, middle_a), (middle_b, bottom)
        inner = r - g

        def box(x, y, w, h):
            return f"M{x} {y}h{w}v{h}h{-w}z"

        # Top-left corner: edge ring and inner quarter disk, without overlap.
        ring = f"M0 {r}A{r} {r} 0 0 1 {r} 0V{g}A{inner} {inner} 0 0 0 {g} {r}Z"
        disk = f"M{g} {r}A{inner} {inner} 0 0 1 {r} {g}V{r}Z"
        corners = {"topleft": (None, upper), "topright": (f"matrix(-1,0,0,1,{r},0)", upper),
                   "bottomleft": (f"matrix(1,0,0,-1,0,{r})", lower),
                   "bottomright": (f"matrix(-1,0,0,-1,{r},{r})", lower)}
        for side, (turn, fill) in corners.items():
            x = self.x
            self.x += r + 4
            # Mirrored bottom corners need their gradient stops reversed.
            stops = (fill[1], fill[0]) if side.startswith("bottom") else fill
            transform = f' transform="{turn}"' if turn else ""
            self.pieces.append(
                f'<g id="{name}-{side}" transform="translate({x},0)">'
                f'<rect width="{r}" height="{r}" fill="#000000" fill-opacity="0"/>'
                f'<g{transform}><path d="{disk}" {self.paint(stops, 0, r)}/>'
                f'<path d="{ring}" {self.paint(edge, 0, r)}/></g></g>')
        self.piece(f"{name}-top", r, r, [(box(0, 0, r, g), edge), (box(0, g, r, inner), upper)])
        self.piece(f"{name}-bottom", r, r, [(box(0, 0, r, inner), lower), (box(0, inner, r, g), edge)])
        centre = (middle_a, middle_b)
        self.piece(f"{name}-left", r, r, [(box(0, 0, g, r), edge), (box(g, 0, inner, r), centre)])
        self.piece(f"{name}-right", r, r, [(box(0, 0, inner, r), centre), (box(inner, 0, g, r), edge)])
        self.piece(name, r, r, [(box(0, 0, r, r), centre)])

    def text(self):
        return ('<?xml version="1.0" encoding="UTF-8"?>\n'
                '<!-- SPDX-License-Identifier: GPL-3.0-or-later -->\n'
                f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.x}" height="64">'
                f'<defs>{"".join(self.definitions)}</defs>{"".join(self.pieces)}</svg>\n')


ARROWS = {"down": "M1.5 3.5L5 7L8.5 3.5L9.5 4.5L5 9L.5 4.5Z", "up": "M1.5 6.5L5 3L8.5 6.5L9.5 5.5L5 1L.5 5.5Z",
          "left": "M6.5 1.5L3 5L6.5 8.5L5.5 9.5L1 5L5.5.5Z", "right": "M3.5 1.5L7 5L3.5 8.5L4.5 9.5L9 5L4.5.5Z"}


# ---------------------------------------------------------------- tokens

def tokens(base, night, glass):
    """Every colour of one variant, clamped to WCAG AA."""
    top, middle, bottom, accent, ink = base
    tk = settings(night)
    end = WHITE if night else BLACK
    text = mix(ink, end, tk["text"])
    deep = mix(middle, top, 0.35) if night else mix(top, WHITE, 0.70)  # file area, opaque
    window = middle
    # Gels: top, just above the cut, just below it, bottom.
    if night:
        rest = [mix(top, WHITE, 0.13), mix(top, WHITE, 0.07), top, mix(top, WHITE, 0.04)]
        hover = [mix(c, accent, 0.22) for c in rest]
        active = [mix(accent, BLACK, t) for t in (0.48, 0.56, 0.66, 0.54)]
    else:
        rest = [WHITE, mix(WHITE, middle, 0.45), mix(middle, accent, 0.04), mix(WHITE, middle, 0.60)]
        hover = [mix(c, accent, 0.12) for c in rest]
        active = [mix(accent, WHITE, t) for t in (0.78, 0.60, 0.46, 0.64)]
    selection = active[1]
    row = mix(deep, accent, 0.20 if night else 0.14)

    # AB glass: raise the opacity until text reads over the worst backdrop. Places
    # headers are painted by KDE as 60 % window text and 40 % window background,
    # and a window that is already open keeps its mode, so they must also read
    # with the other mode behind them.
    window_kde = mix(middle, WHITE, 0.20) if night else mix(mix(middle, accent, 0.25), BLACK, 0.22)
    text_kde = WHITE if night else BLACK
    header = mix(window_kde, text_kde, 0.6)
    other = LIGHT_BACKDROP if night else DARK_BACKDROP
    adverse = WHITE if night else BLACK
    alpha = tk["opacity"]
    while (min(min(contrast(text, mix(adverse, c, alpha)) for c in (top, middle, bottom)) - 0.1,
               min(contrast(header, mix(other, c, alpha)) for c in (top, middle, bottom))) < 4.5):
        alpha = round(alpha + 0.01, 2)
        if alpha > 0.96:
            raise ValueError("glass cannot be made readable")
    alpha = max(alpha, 0.77)
    menu_alpha = min(0.96, alpha + 0.14)
    if not glass:
        alpha = menu_alpha = 1.0

    solids = [window, deep, row, *rest, *hover, *active]
    text = reach(text, end, solids, 4.6)
    muted = reach(mix(text, window, 0.45), end, [window, deep], 3.05 if night else 4.5)
    link = reach(mix(accent, text, 0.30), end, [window, deep], 4.6)
    border = reach(mix(accent, text, tk["border"]), end, [window, deep, rest[1]], 3.05)
    focus = reach(accent, end, [window, deep], 3.05)
    on_focus = max((WHITE, BLACK), key=lambda c: contrast(c, focus))
    return {"top": top, "middle": middle, "bottom": bottom, "accent": accent, "text": text,
            "muted": muted, "link": link, "border": border, "focus": focus, "on_focus": on_focus,
            "deep": deep, "window": window, "rest": rest, "hover": hover, "active": active,
            "selection": selection, "row": row, "alpha": alpha, "menu_alpha": menu_alpha,
            "window_kde": window_kde, "text_kde": text_kde, "header": header, "glass": glass}


# ---------------------------------------------------------------- artwork

def artwork(t):
    svg = Svg()

    def one(colour, alpha=1.0):
        return (colour, alpha)

    def gel(colours, alpha=1.0):
        return [(c, alpha) for c in colours]

    def states(element, radius, fills, edges, width=1):
        for state, fill, edge in zip(STATES, fills, edges):
            svg.frame(f"{element}-{state}", radius, *fill, edge, width)

    def flat(colour, alpha=1.0):
        return [(colour, alpha)] * 4

    top, middle, bottom, deep = t["top"], t["middle"], t["bottom"], t["deep"]
    rest, hover, active = t["rest"], t["hover"], t["active"]
    border, focus, text, row = t["border"], t["focus"], t["text"], t["row"]
    nothing = one(t["window"], 0.0)
    clear = [nothing] * 4

    # Buttons, combos, fields and tabs: gel capsules.
    states("btn", 16, [gel(rest), gel(hover), gel(active), gel(active)],
           [one(border), one(focus), one(focus), one(focus)])
    # Toolbar buttons have no box at rest.
    states("tbtn", 16, [clear, gel(hover), gel(active), gel(active)], [nothing, one(border), one(focus), one(focus)])
    states("le", 16, [flat(deep)] * 4, [one(border), one(focus), one(focus), one(focus)])
    states("tab", 16, [clear, gel(hover), gel(active), gel(active)], [nothing, one(border), one(border), one(border)])
    # Selected files and places.
    states("itemview", 12, [clear, flat(row), gel(active), gel(active)], [nothing, one(row), one(border), one(border)])
    states("menuitem", 12, [clear, gel(active), gel(active), gel(active)],
           [nothing, one(border), one(border), one(border)])
    # Menus and tooltips: rounded glass with a crisp 1 px edge.
    between = one(mix(top, middle, 0.5), t["menu_alpha"])
    for element in ("menu", "tooltip"):
        svg.frame(f"{element}-normal", 12, one(top, t["menu_alpha"]), between, between,
                  one(middle, t["menu_alpha"]), one(border))
    svg.piece("window-normal", 64, 64, [("M0 0h64v64H0z", tuple((c, t["alpha"]) for c in (top, middle, bottom)))])
    states("scroll", 8, [flat(border, 0.75), flat(border), flat(focus), flat(focus)], [nothing] * 4)
    svg.frame("groove-normal", 8, *flat(text, 0.10), nothing)
    states("progress", 8, [flat(text, 0.12)] * 4, [nothing] * 4)
    # Kvantum paints the travelled part of a slider with the "toggled" state.
    states("sl", 8, [flat(text, 0.12)] * 2 + [flat(focus)] * 2, [nothing] * 4)
    # Details header: opaque, so rows never show through while scrolling.
    states("header", 2, [gel(rest), gel(hover), gel(active), gel(active)], [one(border, 0.45)] * 4)
    states("bar", 8, [flat(focus)] * 4, [nothing] * 4)
    svg.frame("common-normal", 4, *clear, nothing)
    svg.frame("group-normal", 12, *clear, one(border, 0.45))
    svg.frame("focus", 12, *clear, one(focus), 2)

    for state in (*STATES, "disabled"):
        colour = one(t["muted"] if state == "disabled" else text)
        for direction, path in ARROWS.items():
            svg.piece(f"arrow-{direction}-{state}", 10, 10, [(path, colour)])
        svg.piece(f"tree-minus-{state}", 10, 10, [(ARROWS["down"], colour)])
        svg.piece(f"tree-plus-{state}", 10, 10, [(ARROWS["right"], colour)])
        svg.piece(f"tab-close-{state}", 10, 10, [("M2 1L5 4L8 1L9 2L6 5L9 8L8 9L5 6L2 9L1 8L4 5L1 2Z", colour)])
    for direction in ("right", "left"):
        for state in ("normal", "focused"):
            svg.piece(f"menuitem-{direction}-{state}", 10, 10, [(ARROWS[direction], one(text))])

    square = "M4 0h8a4 4 0 0 1 4 4v8a4 4 0 0 1-4 4H4a4 4 0 0 1-4-4V4a4 4 0 0 1 4-4z"
    hole = "M4 1.5h8a2.5 2.5 0 0 1 2.5 2.5v8a2.5 2.5 0 0 1-2.5 2.5H4A2.5 2.5 0 0 1 1.5 12V4A2.5 2.5 0 0 1 4 1.5z"
    disk = "M8 0a8 8 0 1 1 0 16a8 8 0 1 1 0-16z"
    centre = "M8 1.5a6.5 6.5 0 1 1 0 13a6.5 6.5 0 1 1 0-13z"
    tick = "M3.2 8.2L4.8 6.6L7 8.8L11.4 4.4L13 6L7 12Z"
    dot = "M8 4.5a3.5 3.5 0 1 1 0 7a3.5 3.5 0 1 1 0-7z"
    selected = one(t["selection"])
    for prefix in ("", "menu-", "item-"):
        for state in ("normal", "focused"):
            svg.piece(f"{prefix}checkbox-{state}", 16, 16, [(square, one(border)), (hole, one(deep))])
            svg.piece(f"{prefix}checkbox-checked-{state}", 16, 16,
                      [(square, one(border)), (hole, selected), (tick, one(text))])
            svg.piece(f"{prefix}checkbox-tristate-{state}", 16, 16,
                      [(square, one(border)), (hole, selected), ("M4 7h8v2H4z", one(text))])
            svg.piece(f"{prefix}radio-{state}", 16, 16, [(disk, one(border)), (centre, one(deep))])
            svg.piece(f"{prefix}radio-checked-{state}", 16, 16,
                      [(disk, one(border)), (centre, selected), (dot, one(text))])
    knob = "M10 1a9 9 0 1 1 0 18a9 9 0 1 1 0-18z"
    knob_face = "M10 2.5a7.5 7.5 0 1 1 0 15a7.5 7.5 0 1 1 0-15z"
    for state in ("normal", "focused", "pressed", "disabled"):
        svg.piece(f"slidercursor-{state}", 20, 20, [(knob, one(border)), (knob_face, one(rest[0]))])
    return svg.text()


# ---------------------------------------------------------------- kvconfig

def kvconfig(name, t):
    text = t["text"]
    glass = str(t["glass"]).lower()
    colours = dict(text__normal__color=text, text__focus__color=text, text__press__color=text,
                   text__toggle__color=text, text__shadow="false", text__bold="false")

    def section(title, **values):
        return f"[{title}]\n" + "".join(f"{k.replace('__', '.')}={v}\n" for k, v in values.items())

    def piece(title, element, side, expansion=0, interior=True, **extra):
        values = dict(frame="true", frame__element=element, frame__top=side, frame__bottom=side,
                      frame__left=side, frame__right=side, frame__expansion=expansion,
                      interior=str(interior).lower(), interior__element=element, **colours,
                      text__italic="false")
        values.update(extra)
        values.setdefault("frame__expandedElement", values["frame__element"])
        return section(title, **values)

    margin = dict(text__margin__left=4, text__margin__right=4, text__margin__top=1,
                  text__margin__bottom=1, text__iconspacing=6)
    arrow = dict(indicator__element="arrow", indicator__size=10)
    empty = dict(frame="false", interior="false", **colours)

    parts = [
        section("%General", author="Lucent", comment="Lucent AB glass", composite="true",
                translucent_windows=glass, blurring="false", popup_blurring="false", reduce_window_opacity=0,
                reduce_menu_opacity=0, menu_shadow_depth=0, tooltip_shadow_depth=0, x11drag="none",
                alt_mnemonic="true", scroll_width=10, scroll_arrows="false", scroll_min_extent=48,
                transient_scrollbar="true", transient_groove="false", scrollbar_in_view="false",
                spread_menuitems="false", toolbar_icon_size=22, small_icon_size=16, button_icon_size=16,
                slider_width=4, slider_handle_width=20, slider_handle_length=20, check_size=16,
                progressbar_thickness=8, spread_progressbar="true", splitter_width=1, combo_menu="true",
                square_combo_button="false", joined_inactive_tabs="false", attach_active_tab="false",
                group_toolbar_buttons="false", toolbar_item_spacing=4, layout_spacing=4,
                animate_states="false", no_window_pattern="true", respect_DE="true", submenu_overlap=0),
        section("GeneralColors", window__color=t["window"], base__color=t["deep"],
                alt__base__color=mix(t["deep"], t["window"], 0.5), button__color=t["rest"][1],
                light__color=t["rest"][0], mid__light__color=t["rest"][1], mid__color=t["window"],
                dark__color=t["border"], shadow__color=BLACK, highlight__color=t["selection"],
                inactive__highlight__color=t["selection"], text__color=text, window__text__color=text,
                button__text__color=text, disabled__text__color=t["muted"], tooltip__base__color=t["top"],
                tooltip__text__color=text, highlight__text__color=text, link__color=t["link"],
                link__visited__color=t["link"], progress__indicator__text__color=t["on_focus"]),
        section("Hacks", transparent_dolphin_view="false", transparent_ktitle_label="true",
                respect_darkness="true", transparent_menutitle="true", normal_default_pushbutton="true",
                blur_translucent="false", no_selection_tint="true", tint_on_mouseover=0),
        piece("PanelButtonCommand", "btn", 8, 40, **margin),
        piece("PanelButtonTool", "tbtn", 8, 40, **margin, **arrow),
        piece("ToolbarButton", "tbtn", 8, 40, **margin, **arrow),
        piece("ComboBox", "btn", 8, 40, **margin, **arrow),
        piece("DropDownButton", "btn", 8, 40, indicator__element="arrow-down", indicator__size=10),
        piece("IndicatorSpinBox", "btn", 6, 40, **arrow),
        piece("LineEdit", "le", 8, 40, **margin),
        piece("ToolbarLineEdit", "le", 8, 40, **margin),
        piece("Tab", "tab", 8, 40, indicator__element="tab", indicator__size=10, text__margin__left=10,
              text__margin__right=10, text__margin__top=2, text__margin__bottom=2),
        piece("ItemView", "itemview", 6, 32, text__margin__left=4, text__margin__right=4,
              text__margin__top=2, text__margin__bottom=2),
        piece("MenuItem", "menuitem", 8, 40, indicator__element="menuitem", indicator__size=10,
              text__margin__left=6, text__margin__right=6, text__margin__top=2, text__margin__bottom=2),
        piece("Menu", "menu", 12),  # same radius as the popup clip in niri-dolphin.kdl
        piece("ToolTip", "tooltip", 6),
        piece("ScrollbarSlider", "scroll", 4, 10, indicator__size=0),
        piece("ScrollbarGroove", "groove", 4, 10),
        piece("Progressbar", "progress", 3, 8),
        piece("ProgressbarContents", "bar", 3, 8),
        piece("Slider", "sl", 2, 8),
        piece("HeaderSection", "header", 2, **margin),
        piece("GenericFrame", "common", 1, interior=False),
        piece("GroupBox", "group", 6, interior=False),
        piece("Focus", "focus", 2, 16, interior=False),
    ]
    parts += [section(title, frame="false", interior=glass, interior__element="window", text__normal__color=text)
              for title in ("Window", "WindowTranslucent", "Dialog", "DialogTranslucent")]
    parts += [section(title, **empty) for title in (
        "Toolbar", "MenuBar", "MenuBarItem", "Dock", "DockTitle", "TabFrame", "TabBarFrame",
        "StatusBar", "SizeGrip", "TitleBar", "ToolboxTab")]
    parts += [
        section("Splitter", **empty, indicator__size=0),
        section("CheckBox", frame="false", interior__element="checkbox", text__normal__color=text),
        section("RadioButton", frame="false", interior__element="radio", text__normal__color=text),
        section("SliderCursor", frame="false", interior__element="slidercursor"),
        section("IndicatorArrow", **arrow),
        section("TreeExpander", indicator__element="tree", indicator__size=10),
        section("Scrollbar", **arrow),
    ]
    return "# SPDX-License-Identifier: GPL-3.0-or-later\n" + "\n".join(parts)


def color_scheme(name, t):
    def triple(colour):
        return ",".join(map(str, rgb(colour)))

    def group(title, normal, alternate, text=t["text"], muted=t["muted"], link=t["link"]):
        keys = dict(BackgroundNormal=normal, BackgroundAlternate=alternate, ForegroundNormal=text,
                    ForegroundInactive=muted, ForegroundActive=text, ForegroundLink=link,
                    ForegroundVisited=link, ForegroundNegative=text, ForegroundNeutral=text,
                    ForegroundPositive=text, DecorationFocus=t["focus"], DecorationHover=t["focus"])
        return f"[{title}]\n" + "".join(f"{k}={triple(v)}\n" for k, v in keys.items())

    window, deep, rest, on = t["window"], t["deep"], t["rest"], t["on_focus"]
    return "\n".join([
        f"# SPDX-License-Identifier: GPL-3.0-or-later\n[General]\nColorScheme={name}\nName={name}\n"
        f"AccentColor={triple(t['focus'])}\n",
        group("Colors:View", deep, mix(deep, window, 0.5)),
        group("Colors:Window", t["window_kde"], mix(t["window_kde"], deep, 0.5), t["text_kde"]),
        group("Colors:Button", rest[1], rest[2]),
        group("Colors:Header", window, deep),
        group("Colors:Tooltip", t["top"], t["middle"]),
        group("Colors:Complementary", window, deep),
        group("Colors:Selection", t["focus"], t["focus"], on, on, on),
    ])


# ---------------------------------------------------------------- output

def theme_name(palette, mode, opaque=False):
    return f"{PREFIX}-{palette}-{mode}" + ("-opaque" if opaque else "")


def generate(out, palette, mode, base):
    for glass in (True, False):
        t = tokens(base, mode == "night", glass)
        name = theme_name(palette, mode, not glass)
        folder = out / name
        folder.mkdir(parents=True, exist_ok=True)
        write_text(folder / f"{name}.svg", artwork(t))
        write_text(folder / f"{name}.kvconfig", kvconfig(name, t))
        if glass:
            write_text(out / f"{name}.colors", color_scheme(name, t))


def main(argv=None):
    parser = argparse.ArgumentParser(description="Lucent AB glass themes for Kvantum.")
    parser.add_argument("out", type=Path)
    parser.add_argument("--palette", action="append", choices=list(CURATED), help="curated palette (default: all)")
    parser.add_argument("--palette-json", action="append", default=[], help="adds the wallpaper palette")
    parser.add_argument("--dynamic-only", action="store_true", help="skip the curated palettes")
    args = parser.parse_args(argv)
    try:
        dynamic = [load_palette(p) for p in args.palette_json]
        if not args.dynamic_only:
            for palette in args.palette or CURATED:
                for mode, base in zip(MODES, CURATED[palette]):
                    generate(args.out, palette, mode, base)
        for mode, base, _ in dynamic:
            generate(args.out, "wallpaper", mode, base)
    except (OSError, ValueError) as error:
        print(f"generate_kvantum: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
