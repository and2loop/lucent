# SPDX-License-Identifier: GPL-3.0-or-later
"""Build assets/emojis.json, the emoji picker data, from Unicode and CLDR.

Usage: emojis.py <emoji-test.txt> <annotations/es.xml> <annotationsDerived/es.xml>
                 <annotations/en.xml> <annotationsDerived/en.xml> <output>
The result is kept in the repository, so installing needs neither source. In Nix:
unicode-emoji (share/unicode/emoji) and cldr-annotations (share/unicode/cldr/common).

Output: {"groups": [...], "emojis": [[char, spanish name, search words, group, english name], ...]}.
"""

import json
import sys
import unicodedata
import xml.etree.ElementTree as ET

GROUPS = {
    "Smileys & Emotion": "Smileys & emotion",
    "People & Body": "People & gestures",
    "Animals & Nature": "Animals & nature",
    "Food & Drink": "Food & drink",
    "Travel & Places": "Travel & places",
    "Activities": "Activities",
    "Objects": "Objects",
    "Symbols": "Symbols",
    "Flags": "Flags",
}
SYMBOLS = "Signs & arrows"
TONES = {chr(c) for c in range(0x1F3FB, 0x1F400)}
VS16 = "\ufe0f"

def fold(text):
    """Lowercase without accents, as the picker folds what is typed."""
    decomposed = unicodedata.normalize("NFD", text)
    return "".join(c for c in decomposed if unicodedata.category(c) != "Mn").casefold()


def annotations(*paths):
    """({emoji: name}, {emoji: [keywords]}) of one language."""
    names, keywords = {}, {}
    for path in paths:
        for node in ET.parse(path).getroot().iter("annotation"):
            emoji = node.get("cp").replace(VS16, "")
            if node.get("type") == "tts":
                names[emoji] = node.text.strip()
            else:
                keywords[emoji] = [word.strip() for word in node.text.split("|")]
    return names, keywords


def main(test, es, es_derived, en, en_derived, output):
    names, keywords = annotations(es, es_derived)
    english_names, english_keywords = annotations(en, en_derived)

    def entry(char, group):
        emoji = char.replace(VS16, "")
        name = names[emoji]
        english = english_names.get(emoji, name)
        sources = [name, *keywords.get(emoji, []), english, *english_keywords.get(emoji, [])]
        words = fold(" ".join(sources)).replace(":", " ").replace(",", " ").split()
        return [char, name, " ".join(dict.fromkeys(words)), group, english]

    groups, emojis, seen, group = [], [], set(), None
    with open(test, encoding="utf-8") as stream:
        for line in stream:
            if line.startswith("# group:"):
                group = GROUPS.get(line.split(":", 1)[1].strip())
                if group:
                    groups.append(group)
                continue
            if group is None or "; fully-qualified" not in line:
                continue
            char = "".join(chr(int(code, 16)) for code in line.split(";")[0].split())
            if TONES & set(char):
                continue
            seen.add(char.replace(VS16, ""))
            if char.replace(VS16, "") in names:
                emojis.append(entry(char, len(groups) - 1))
    groups.append(SYMBOLS)
    for char in names:
        if char not in seen and len(char) == 1 and unicodedata.category(char) in ("Sm", "So", "Sc", "Pd", "Po", "Pi", "Pf"):
            emojis.append(entry(char, len(groups) - 1))
    assert len(emojis) > 1700, len(emojis)
    assert any(e[0] == "❤️" and "corazon" in e[2] and e[1] != e[4] for e in emojis)
    assert any(e[0] == "→" and "arrow" in e[2] for e in emojis)
    with open(output, "w", encoding="utf-8") as stream:
        json.dump({"groups": groups, "emojis": emojis}, stream, ensure_ascii=False, separators=(",", ":"))
        stream.write("\n")


if __name__ == "__main__":
    main(*sys.argv[1:])
