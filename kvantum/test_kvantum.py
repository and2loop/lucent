#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Checks the generated themes, their WCAG contrast and the Dolphin wrapper."""
import configparser
import json
import os
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ElementTree
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "palette")]

import extract_palette  # noqa: E402
import generate_kvantum as kv  # noqa: E402
from lucent_color import contrast, hex_color  # noqa: E402

WRAPPER = HERE / "lucent-dolphin"
STORE = "/nix/" + "store/"
TABLE = []


def ini(path):
    parser = configparser.ConfigParser(interpolation=None, strict=True)
    parser.optionxform = str
    parser.read_string(path.read_text(encoding="utf-8"))
    return parser


class Themes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory()
        root = Path(cls.temporary.name)
        cls.out = root / "themes"
        arguments = [str(cls.out)]
        # A dynamic palette from a warm synthetic picture, both modes.
        pixels = [(214, 96, 40)] * 300 + [(40, 30, 70)] * 500 + [(235, 225, 205)] * 200
        for mode in kv.MODES:
            path = root / f"{mode}.json"
            path.write_text(json.dumps(extract_palette.build(pixels, mode)))
            arguments += ["--palette-json", str(path)]
        assert kv.main(arguments) == 0
        cls.variants = [(p, m) for p in [*kv.CURATED, "wallpaper"] for m in kv.MODES]

    @classmethod
    def tearDownClass(cls):
        cls.temporary.cleanup()

    def test_all_variants_exist(self):
        self.assertEqual(len([p for p in self.out.iterdir() if p.is_dir()]), 2 * len(self.variants))
        self.assertEqual(len(list(self.out.glob("*.colors"))), len(self.variants))
        for path in self.out.rglob("*"):
            if path.is_file():
                self.assertNotIn(STORE, path.read_text(encoding="utf-8"), path.name)

    def test_svg_has_every_element_the_config_names(self):
        for palette, mode in self.variants:
            for opaque in (False, True):
                name = kv.theme_name(palette, mode, opaque)
                svg = ElementTree.parse(self.out / name / f"{name}.svg").getroot()
                ids = [e.get("id") for e in svg.iter() if e.get("id")]
                self.assertEqual(len(ids), len(set(ids)), name)
                config = ini(self.out / name / f"{name}.kvconfig")
                for section in config.values():
                    # The focus ring is the one element without states.
                    state = "" if section.name == "Focus" else "-normal"
                    if section.get("frame") == "true":
                        element = section["frame.element"]
                        for side in ("top", "bottom", "left", "right", "topleft", "bottomright"):
                            self.assertIn(f"{element}{state}-{side}", ids, (name, section.name))
                    if section.get("interior") == "true":
                        self.assertIn(f"{section['interior.element']}{state}", ids, (name, section.name))
                # Progress fill and travelled slider must be drawable.
                for element in ("bar-normal", "progress-normal", "sl-toggled", "header-normal",
                                "arrow-down-normal", "slidercursor-normal"):
                    self.assertIn(element, ids, name)

    def test_kept_fixes(self):
        for palette, mode in self.variants:
            name = kv.theme_name(palette, mode)
            config = ini(self.out / name / f"{name}.kvconfig")
            self.assertGreaterEqual(int(config["%General"]["progressbar_thickness"]), 8)
            self.assertEqual(config["%General"]["spread_progressbar"], "true")
            self.assertEqual(config["%General"]["splitter_width"], "1")
            for title in ("ComboBox", "ToolbarButton", "PanelButtonTool"):
                self.assertEqual(config[title]["indicator.element"], "arrow")
            self.assertEqual(config["Menu"]["frame.top"], "12")
            self.assertEqual(config["HeaderSection"]["interior.element"], "header")

    def test_contrast(self):
        for palette, mode in self.variants:
            night = mode == "night"
            name = kv.theme_name(palette, mode)
            colours = ini(self.out / name / f"{name}.kvconfig")["GeneralColors"]
            scheme = ini(self.out / f"{name}.colors")
            svg = (self.out / name / f"{name}.svg").read_text()
            window = ElementTree.fromstring(svg.encode())
            gradient = next(e for e in window.iter() if e.get("id") == "window-normal")
            paint = gradient[1].get("fill")[5:-1]
            stops = [(s.get("stop-color"), float(s.get("stop-opacity")))
                     for g in window.iter() if g.get("id") == paint for s in g]
            alpha = stops[0][1]
            text = colours["text.color"]
            solids = [colours[k] for k in ("window.color", "base.color", "button.color", "highlight.color")]
            adverse = kv.WHITE if night else kv.BLACK
            header = kv.mix(self.triple(scheme["Colors:Window"]["BackgroundNormal"]),
                            self.triple(scheme["Colors:Window"]["ForegroundNormal"]), 0.6)
            own = kv.LIGHT_BACKDROP if not night else kv.DARK_BACKDROP
            other = kv.DARK_BACKDROP if not night else kv.LIGHT_BACKDROP
            measured = {
                "text": min(contrast(text, c) for c in solids),
                "glass": min(contrast(text, kv.mix(adverse, c, alpha)) for c, _ in stops),
                "muted": min(contrast(colours["disabled.text.color"], c) for c in solids[:2]),
                "link": min(contrast(colours["link.color"], c) for c in solids[:2]),
                "border": min(contrast(colours["dark.color"], c) for c in solids[:2]),
                "header": min(contrast(header, kv.mix(own, c, alpha)) for c, _ in stops),
                "header_other": min(contrast(header, kv.mix(other, c, alpha)) for c, _ in stops),
            }
            TABLE.append((name, alpha, measured))
            minimum = {"text": 4.5, "glass": 4.5, "muted": 3.0 if night else 4.5, "link": 4.5,
                       "border": 3.0, "header": 4.5 if night else 6.2, "header_other": 4.5}
            for key, value in minimum.items():
                self.assertGreaterEqual(measured[key], value, (name, key))
            if palette != "wallpaper":
                self.assertTrue(0.77 <= alpha <= 0.82, (name, alpha))
            else:
                self.assertTrue(0.77 <= alpha <= 0.90, (name, alpha))

    @staticmethod
    def triple(value):
        return hex_color(int(v) for v in value.split(","))

    def test_rejects_bad_palette(self):
        path = Path(self.temporary.name) / "bad.json"
        path.write_text('{"mode": "day", "kvantum": {"up": "red"}}')
        with self.assertRaises(ValueError):
            kv.load_palette(path)


class Wrapper(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.home = Path(self.temporary.name)
        self.themes = self.home / "themes"
        kv.main([str(self.themes), "--palette", "clear-sky", "--palette", "meadow"])
        fake = self.home / "dolphin"
        fake.write_text('#!/bin/sh\necho "$*|${QT_STYLE_OVERRIDE:-unset}"\n')
        fake.chmod(0o755)
        self.state = self.home / ".config" / "lucent"
        self.state.mkdir(parents=True)
        self.config = self.home / ".config" / "Kvantum" / "kvantum.kvconfig"

    def tearDown(self):
        self.temporary.cleanup()

    def run_wrapper(self, desktop):
        environment = {"HOME": str(self.home), "PATH": os.environ["PATH"], "XDG_CURRENT_DESKTOP": desktop,
                       "LUCENT_DOLPHIN": str(self.home / "dolphin"),
                       "LUCENT_KVANTUM_THEMES": str(self.themes)}
        return subprocess.run(["bash", str(WRAPPER), "--new-window", "a b"], env=environment,
                              capture_output=True, text=True, check=True).stdout.strip()

    def test_syntax_and_portability(self):
        subprocess.run(["bash", "-n", str(WRAPPER)], check=True)
        text = WRAPPER.read_text()
        self.assertNotIn(STORE, text)
        self.assertNotIn("export QT_STYLE_OVERRIDE", text)

    def test_niri_follows_state(self):
        (self.state / "palette").write_text("meadow\n")
        (self.state / "mode").write_text("night\n")
        self.assertEqual(self.run_wrapper("niri"),
                         "-platformtheme qt6ct -style kvantum --new-window a b|unset")
        self.assertIn("theme=LucentAB-meadow-night\n", self.config.read_text())
        name = "LucentAB-meadow-night"
        self.assertTrue((self.config.parent / name / f"{name}.svg").is_file())
        self.assertTrue((self.home / ".local/share/color-schemes" / f"{name}.colors").is_file())
        # Switching mode keeps the files of the theme an open window is using.
        (self.state / "mode").write_text("day\n")
        (self.state / "reduce-transparency").write_text("1\n")
        self.run_wrapper("niri")
        self.assertIn("theme=LucentAB-meadow-day-opaque\n", self.config.read_text())
        self.assertTrue((self.config.parent / name / f"{name}.svg").is_file())

    def test_unknown_palette_falls_back(self):
        (self.state / "palette").write_text("../../nowhere\n")
        self.run_wrapper("niri")
        self.assertIn("theme=LucentAB-clear-sky-day\n", self.config.read_text())

    def test_other_desktops_get_plain_dolphin_and_their_theme_back(self):
        self.config.parent.mkdir(parents=True)
        self.config.write_text("[General]\ntheme=KvArc\n")
        self.run_wrapper("niri")
        self.assertEqual(self.run_wrapper("KDE"), "--new-window a b|unset")
        self.assertEqual(self.config.read_text(), "[General]\ntheme=KvArc\n")


def report():
    print(f"\n{'theme':34} alpha   text  glass  muted   link border header other")
    for name, alpha, m in TABLE:
        print(f"{name:34} {alpha:5.2f} " + " ".join(f"{v:6.2f}" for v in m.values()))


if __name__ == "__main__":
    result = unittest.main(exit=False).result
    report()
    sys.exit(0 if result.wasSuccessful() else 1)
