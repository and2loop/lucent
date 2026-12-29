#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Extracts the roles of 10 pictures in both modes and checks every WCAG pair.

    test_extract_palette.py [--wallpapers DIR]

The pictures are the four bundled wallpapers (assets/wallpapers by default) and
six synthetic extremes written on the fly.
"""
import argparse
import json
import re
import struct
import subprocess
import sys
import tempfile
import unittest
import zlib
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import extract_palette  # noqa: E402
from lucent_color import CURATED, MODES, ORBS, TOKENS, WHITE, contrast  # noqa: E402

WALLPAPERS = HERE.parent / "assets" / "wallpapers"
EXTREMES = {"white": (255, 255, 255), "black": (0, 0, 0), "neon-yellow": (255, 255, 0),
            "neon-magenta": (255, 0, 255), "red": (230, 0, 0), "grey": (128, 128, 128)}
KEYS = ("primary", "toggleOn", "secondaryGel", "selection", "focusRing", "text", "textMuted", "surface",
        "glassTint", "border", "orbStops", "niriBorder", "gtkAccent", "kvantum", "onPrimary", "onGtkAccent",
        "onSelection", "knobBorder")
HEX = re.compile(r"#[0-9A-F]{6}\Z")
TABLE = []


def png(path, colour, width=96, height=64):
    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

    rows = (b"\x00" + bytes(colour) * width) * height
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))


def measure(result):
    """name -> (ratio, minimum)."""
    surface = result["surface"]
    water = [result["kvantum"][k] for k in ("up", "middle", "down")]

    def worst(colour):
        return min(contrast(colour, c) for c in [surface, *water])

    pairs = {"text": (worst(result["text"]), 7.0), "textMuted": (worst(result["textMuted"]), 4.5),
             "primary": (worst(result["primary"]), 3.0), "ink": (contrast(result["primary"], "#000000"), 4.5), "border": (worst(result["border"]), 3.0),
             "focusRing": (worst(result["focusRing"]), 3.0), "niriBorder": (worst(result["niriBorder"]), 3.0),
             "toggleOn": (contrast(result["toggleOn"], surface), 3.0),
             "selection": (contrast(result["selection"], surface), 3.0),
             "orb": (contrast(result["orbStops"][0], surface), 3.0),
             "gtkAccent": (contrast(result["gtkAccent"], surface), 3.0),
             "onGtk": (contrast(WHITE, result["gtkAccent"]), 4.5),
             "onPrimary": (contrast(result["onPrimary"], result["primary"]), 4.5),
             "onSelect": (contrast(result["onSelection"], result["selection"]), 4.5)}
    if result["mode"] == "night":
        pairs["knob"] = (contrast(result["knobBorder"], result["toggleOn"]), 4.0)
    return pairs


class Extraction(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory()
        cls.pictures = sorted(p for p in WALLPAPERS.glob("*") if p.suffix in (".jpg", ".png"))
        for name, colour in EXTREMES.items():
            path = Path(cls.temporary.name) / f"{name}.png"
            png(path, colour)
            cls.pictures.append(path)

    @classmethod
    def tearDownClass(cls):
        cls.temporary.cleanup()

    def test_ten_pictures_in_both_modes(self):
        self.assertEqual(len(self.pictures), 10, f"expected 4 wallpapers in {WALLPAPERS}")
        for picture in self.pictures:
            for mode in MODES:
                with self.subTest(picture=picture.name, mode=mode):
                    result = json.loads(json.dumps(extract_palette.extract(picture, mode)))
                    for key in KEYS:
                        self.assertIn(key, result)
                    self.assertEqual(result["mode"], mode)
                    self.assertEqual(sorted(result["kvantum"]), sorted(TOKENS))
                    colours = [v for k, v in result.items() if k not in ("schema", "mode", "source", "kvantum",
                                                                         "orbStops")]
                    for colour in [*colours, *result["orbStops"], *result["kvantum"].values()]:
                        self.assertRegex(colour, HEX)
                    pairs = measure(result)
                    TABLE.append((picture.stem, mode, pairs))
                    for name, (ratio, minimum) in pairs.items():
                        self.assertGreaterEqual(ratio, minimum, name)

    def test_curated_palettes_equal_the_shell_theme(self):
        text = (HERE.parent / "shell" / "Theme.qml").read_text(encoding="utf-8")

        def table(name):
            body = text.split(f"readonly property var {name}: ({{", 1)[1].split("})", 1)[0]
            return json.loads("{" + body + "}")

        self.assertEqual(table("palettes"), {n: [list(m) for m in p] for n, p in CURATED.items()})
        self.assertEqual(table("paletteOrbs"), {n: list(o) for n, o in ORBS.items()})

    def test_grey_pictures_take_the_fallback_hue(self):
        for name in ("white", "black", "grey"):
            result = extract_palette.extract(Path(self.temporary.name) / f"{name}.png", "day")
            self.assertTrue(result["source"]["monochrome"], name)
        self.assertFalse(extract_palette.extract(Path(self.temporary.name) / "red.png", "day")
                         ["source"]["monochrome"])

    def test_cli(self):
        picture = Path(self.temporary.name) / "red.png"
        command = [sys.executable, "-B", str(HERE / "extract_palette.py")]
        output = subprocess.run([*command, str(picture), "night", "--json"], capture_output=True, text=True,
                                check=True).stdout
        self.assertEqual(json.loads(output)["mode"], "night")
        broken = Path(self.temporary.name) / "broken.jpg"
        for content in (b"not an image", b"\xff\xd8\xff\xd9", b"\x89PNG\r\n\x1a\n"):
            broken.write_bytes(content)
            failed = subprocess.run([*command, str(broken), "day"], capture_output=True, text=True)
            self.assertEqual(failed.returncode, 1, content)
            self.assertNotIn("Traceback", failed.stderr)


def report():
    for mode in MODES:
        rows = [(n, p) for n, m, p in TABLE if m == mode]
        if not rows:
            continue
        names = list(rows[0][1])
        print(f"\n{mode:15}" + "".join(f"{n[:9]:>10}" for n in names))
        for picture, pairs in rows:
            print(f"{picture:15}" + "".join(f"{pairs[n][0]:10.2f}" for n in names))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--wallpapers", type=Path, default=WALLPAPERS)
    arguments, rest = parser.parse_known_args()
    WALLPAPERS = arguments.wallpapers
    outcome = unittest.main(argv=[sys.argv[0], *rest], exit=False).result
    report()
    sys.exit(0 if outcome.wasSuccessful() else 1)
