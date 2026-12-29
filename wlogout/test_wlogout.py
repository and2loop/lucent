#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Checks the wlogout style, the bilingual layout, the icons and WCAG contrast."""
import json
import re
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ElementTree
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "palette")]

import extract_palette  # noqa: E402
import generate_wlogout as menu  # noqa: E402
from lucent_color import TOKENS, contrast  # noqa: E402

NAMES = ["lock", "logout", "sleep", "restart", "shutdown"]
LABELS = {"en": ["Lock", "Log out", "Sleep", "Restart", "Shut down"],
          "es": ["Bloquear", "Cerrar sesión", "Suspender", "Reiniciar", "Apagar"]}
TABLE = []


def objects(text):
    decoder, position, found = json.JSONDecoder(), 0, []
    while text[position:].strip():
        position += len(text[position:]) - len(text[position:].lstrip())
        value, position = decoder.raw_decode(text, position)
        found.append(value)
    return found


class Menu(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)

    def tearDown(self):
        self.temporary.cleanup()

    def variants(self):
        for palette, pair in menu.CURATED.items():
            for mode, base, orb in zip(menu.MODES, pair, menu.ORBS[palette]):
                yield palette, mode, base, orb
        pixels = [(214, 96, 40)] * 300 + [(40, 30, 70)] * 500 + [(235, 225, 205)] * 200
        for mode in menu.MODES:
            result = extract_palette.build(pixels, mode)
            yield "wallpaper", mode, tuple(result["kvantum"][k] for k in TOKENS), result["orbStops"][0]

    def test_icons(self):
        self.assertEqual(sorted(p.stem for p in (HERE / "icons").glob("*.svg")), sorted(NAMES))
        for name in NAMES:
            text = (HERE / "icons" / f"{name}.svg").read_text()
            self.assertIn("SPDX-License-Identifier: GPL-3.0-or-later", text)
            self.assertNotIn("href", text)
            ElementTree.fromstring(text.encode())

    def test_layout_in_both_languages(self):
        for lang, labels in LABELS.items():
            self.assertEqual(menu.main([str(self.root), "--lang", lang]), 0)
            entries = objects((self.root / "layout").read_text(encoding="utf-8"))
            self.assertEqual([e["label"] for e in entries], NAMES)
            self.assertEqual([e["text"] for e in entries], labels)
            self.assertEqual(len({e["keybind"] for e in entries}), 5)

    def test_all_and_dynamic(self):
        self.assertEqual(menu.main([str(self.root / "all"), "--all"]), 0)
        self.assertEqual(len(list((self.root / "all").glob("*/style.css"))), 10)
        path = self.root / "night.json"
        path.write_text(json.dumps(extract_palette.build([(20, 120, 90)] * 10, "night")))
        self.assertEqual(menu.main([str(self.root / "dynamic"), "--palette-json", str(path),
                                    "--lock-command", "swaylock"]), 0)
        self.assertEqual(objects((self.root / "dynamic" / "layout").read_text())[0]["action"], "swaylock")

    def test_css(self):
        self.assertEqual(menu.main([str(self.root)]), 0)
        css = (self.root / "style.css").read_text()
        self.assertEqual(css.count("{"), css.count("}"))
        self.assertNotIn("/nix/" + "store/", css.replace(str(HERE), ""))
        self.assertIn("border: 1px solid", css)
        urls = re.findall(r'url\("([^"]+)"\)', css)
        self.assertEqual(len(urls), 20)
        # One highlighted card at a time: the ring and the tint belong to the focus.
        rules = dict(re.findall(r"^([^\n{]+) \{\n(.*?)^\}", css, re.M | re.S))
        self.assertIn("inset 0 0 0 2px", rules["button:focus"])
        self.assertFalse([s for s in rules if "hover" in s and "border" in rules[s] + s])
        glass = [re.sub(r"[\d.]+px", "", rules[f"#lock{s}"]) for s in ("", ":hover", ":focus")]
        self.assertEqual(glass[0], glass[1])
        self.assertNotEqual(glass[0], glass[2])
        for url in urls:
            self.assertTrue(Path(url).is_file(), url)

    def test_missing_icons_fail(self):
        self.assertEqual(menu.main([str(self.root), "--icons-dir", str(self.root / "none")]), 1)
        self.assertFalse((self.root / "style.css").exists())

    def test_contrast(self):
        for palette, mode, base, orb in self.variants():
            t = menu.colours(base, mode, orb)
            faces = t["gel"] + t["hover"]
            seen = [menu.mix(b, c, menu.BUTTON_ALPHA) for b in (menu.WHITE, menu.BLACK) for c in faces]
            measured = {
                "text": min(contrast(t["text"], c) for c in seen),
                "border": min(contrast(t["border"], c) for c in t["gel"]),
                "focus": min(contrast(t["focus"], c) for c in t["gel"]),
                "glyph": min(contrast(menu.WHITE, o) for o in t["orbs"].values()),
            }
            TABLE.append((f"{palette}-{mode}", measured))
            for key, value in measured.items():
                self.assertGreaterEqual(value, 4.5 if key == "text" else 3.0, (palette, mode, key))


def report():
    print(f"\n{'variant':22}  text border  focus  glyph")
    for name, measured in TABLE:
        print(f"{name:22}" + "".join(f"{v:6.2f} " for v in measured.values()))


if __name__ == "__main__":
    result = unittest.main(exit=False).result
    report()
    sys.exit(0 if result.wasSuccessful() else 1)
