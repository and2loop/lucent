# SPDX-License-Identifier: GPL-3.0-or-later
"""Check that en and es define the same keys and that every literal key in use exists."""
import pathlib
import re
import sys

shell = pathlib.Path(sys.argv[1])
text = (shell / "I18n.qml").read_text(encoding="utf-8")


def keys(name):
    start = text.index(f"readonly property var {name}: _dictionary([")
    block = text[start : text.index("\n    ])", start)]
    return re.findall(r'^\s*\["([^"]+)",', block, re.M)


en, es = keys("en"), keys("es")
problems = [f"missing in es: {k}" for k in sorted(set(en) - set(es))]
problems += [f"missing in en: {k}" for k in sorted(set(es) - set(en))]
for name, found in (("en", en), ("es", es)):
    problems += [f"duplicate in {name}: {k}" for k in sorted({k for k in found if found.count(k) > 1})]
for qml in shell.glob("*.qml"):
    for key in re.findall(r'I18n\.(?:t|both)\("([^"]+)"\s*[,)]', qml.read_text(encoding="utf-8")):
        if key not in en:
            problems.append(f"{qml.name}: unknown key {key}")
# Keys also reach I18n through ternaries and concatenations, so every literal
# that starts with a known namespace has to be a key (or a key prefix).
namespaces = {k.split(".")[0] for k in en}
for qml in shell.glob("*.qml"):
    if qml.name == "I18n.qml":
        continue
    for key in re.findall(r'"([A-Za-z]\w*\.[\w.]*)"', qml.read_text(encoding="utf-8")):
        if key.split(".")[0] not in namespaces or key in en:
            continue
        if key.endswith(("_", ".")) and any(k.startswith(key) for k in en):
            continue
        problems.append(f"{qml.name}: unknown key {key}")


def messages(name):
    start = text.index(f"readonly property var {name}: _dictionary([")
    block = text[start : text.index("\n    ])", start)]
    return dict(re.findall(r'^\s*\["([^"]+)", (.*)\],?$', block, re.M))


def holes(value):
    return set(re.findall(r"\{([A-Za-z_]+)\}", value))


english, spanish = messages("en"), messages("es")
for key in sorted(set(english) & set(spanish)):
    if holes(english[key]) != holes(spanish[key]):
        problems.append(f"placeholder mismatch: {key}")
for qml in shell.glob("*.qml"):
    for key, args in re.findall(r'I18n\.t\("([^"]+)", \{([^{}]*)\}', qml.read_text(encoding="utf-8")):
        given = set(re.findall(r"(?:^|,)\s*([A-Za-z_]+)\s*:", args))
        missing = holes(english.get(key, "")) - given
        if missing:
            problems.append(f"{qml.name}: {key} lacks {sorted(missing)}")
# Text that is identical in both languages is a missing translation unless listed here.
SAME = {
    "Agenda", "Apps", "Aurora", "Auto", "Bluetooth", "Color", "Dock", "Lucent", "Niri",
    "NixOS", "Normal", "Terminal", "Wi-Fi", "{n} min",
}
for key in sorted(set(english) & set(spanish)):
    if english[key] == spanish[key] and english[key].strip('"') not in SAME:
        problems.append(f"same text in en and es: {key} {english[key]}")
# The login theme carries its own pairs.
for extra in sys.argv[2:]:
    source = pathlib.Path(extra).read_text(encoding="utf-8")
    for first, second in re.findall(r'\.txt\("([^"]*)",\s*"([^"]*)"\)', source):
        if first == second and first not in SAME:
            problems.append(f"{pathlib.Path(extra).name}: same text in en and es: {first!r}")
if problems:
    sys.exit("\n".join(problems))
