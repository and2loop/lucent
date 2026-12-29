# SPDX-License-Identifier: GPL-3.0-or-later
"""The shell's own Theme.qml keeps the WCAG AA ratios with every palette, curated or from a wallpaper.

Usage: theme-colours.py <source> <Qt declarative prefix>. Theme.qml runs unchanged, on stand-ins for Quickshell.
"""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

SOURCE, QT = pathlib.Path(sys.argv[1]), sys.argv[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(SOURCE / "palette"))
import extract_palette  # noqa: E402
from lucent_color import CURATED, MODES, contrast  # noqa: E402

# Pictures at the ends of what a wallpaper can be: (colour, share).
PICTURES = {
    "white": [((255, 255, 255), 1)], "black": [((0, 0, 0), 1)], "grey": [((128, 128, 128), 1)],
    "yellow": [((255, 255, 0), 1)], "magenta": [((255, 0, 255), 1)], "red": [((230, 0, 0), 1)],
    "green": [((0, 200, 60), 1)], "violet": [((120, 60, 230), 1)],
    "sunset": [((214, 96, 40), 3), ((40, 30, 70), 5), ((235, 225, 205), 2)],
}
TOKENS = ("waterTop waterMid waterBottom text dimmed link primary toggleOn secondaryGel textOnAccent controlBorder "
          "glassEdge focusRing orbNormal orbNoDisturb").split()
STUBS = {
    "import/Quickshell/qmldir": "module Quickshell\nSingleton 1.0 Singleton.qml\nsingleton Quickshell 1.0 Quickshell.qml\n",
    "import/Quickshell/Singleton.qml": "import QtQuick\nQtObject { default property list<QtObject> children }\n",
    "import/Quickshell/Quickshell.qml": "pragma Singleton\nimport QtQuick\nQtObject {\n"
                                        "function env(n) { return '/nowhere' }\nfunction execDetached(c) {}\n}\n",
    "import/Quickshell/Io/qmldir": "module Quickshell.Io\nFileView 1.0 FileView.qml\nProcess 1.0 Process.qml\n",
    "import/Quickshell/Io/FileView.qml": "import QtQuick\nQtObject {\nproperty string path\nproperty bool watchChanges\n"
                                         "property bool printErrors\nsignal fileChanged\nsignal loaded\nsignal loadFailed(int error)\n"
                                         "function reload() {}\nfunction setText(t) {}\nfunction text() { return '' }\n}\n",
    "import/Quickshell/Io/Process.qml": "import QtQuick\nQtObject {\nproperty var command\nproperty bool running\n"
                                        "signal exited(int code)\n}\n",
    "Sounds.qml": "pragma Singleton\nimport QtQuick\nQtObject { function playSound(n) {} }\n",
    "Paths.qml": "pragma Singleton\nimport QtQuick\nQtObject {\n" + "".join(
        f"property string {n}\n" for n in ("dayWallpaper", "nightWallpaper", "bundledDay", "bundledNight",
                                           "valenciaDay", "valenciaNight", "lucentMode", "mkdir")) + "}\n",
    "qmldir": "singleton Theme 1.0 Theme.qml\nsingleton Sounds 1.0 Sounds.qml\nsingleton Paths 1.0 Paths.qml\n",
}
MAIN = """import QtQuick
import "."
QtObject {
    readonly property var steps: %s
    readonly property var tokens: %s
    Component.onCompleted: {
        var out = {}
        for (var s of steps) {
            if (s.file !== undefined)
                Theme.readWallpaperPalette(s.file)
            Theme.palette = s.palette
            Theme.night = s.night
            var row = {}
            for (var t of tokens)
                row[t] = String(Theme[t]).toUpperCase()
            out[s.name] = row
        }
        console.log("RESULT" + JSON.stringify(out))
        Qt.quit()
    }
}
"""


def steps():
    for palette in CURATED:
        for mode in MODES:
            yield {"name": f"{palette}/{mode}", "palette": palette, "night": mode == "night"}
    for name, colours in PICTURES.items():
        pixels = [c for c, share in colours for _ in range(share * 100)]
        for mode in MODES:
            data = json.dumps(extract_palette.build(pixels, mode))
            yield {"name": f"wallpaper:{name}/{mode}", "palette": "wallpaper", "night": mode == "night", "file": data}
    # A damaged or half-written file gives clear-sky, never an unreadable shell.
    good = extract_palette.build([(200, 30, 30)] * 100, "day")
    for name, text in {"empty": "", "cut": json.dumps(good)[:200], "null": "null",
                       "bad colour": json.dumps({**good, "primary": "javascript:0"}),
                       "short": json.dumps({**good, "kvantum": {}})}.items():
        yield {"name": f"damaged:{name}/day", "palette": "wallpaper", "night": False, "file": text}
    # The same file means nothing to a curated palette.
    yield {"name": "meadow with a missing file/day", "palette": "meadow", "night": False}
    yield {"name": "meadow with a missing file/night", "palette": "meadow", "night": True, "file": ""}


def evaluate():
    with tempfile.TemporaryDirectory() as folder:
        root = pathlib.Path(folder)
        for name, text in STUBS.items():
            path = root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        shutil.copyfile(SOURCE / "shell/Theme.qml", root / "Theme.qml")
        (root / "main.qml").write_text(MAIN % (json.dumps(list(steps())), json.dumps(TOKENS)))
        run = subprocess.run([f"{QT}/bin/qml", "-platform", "offscreen", "-I", str(root / "import"), "-I", f"{QT}/lib/qt-6/qml",
                              str(root / "main.qml")],
                             capture_output=True, text=True, timeout=60,
                             env={**os.environ, "QT_FORCE_STDERR_LOGGING": "1", "HOME": folder})
    for line in run.stderr.splitlines() + run.stdout.splitlines():
        if "RESULT" in line:
            return json.loads(line.split("RESULT", 1)[1])
    sys.exit(f"theme-colours: Theme.qml did not run\n{run.stderr[-3000:]}")


failures, worst, found = [], {}, evaluate()
for name, c in found.items():
    palette = name.split("/")[0]
    if palette.startswith("damaged"):
        if c != found["clear-sky/day"]:
            failures.append(f"{name}: does not fall back to clear-sky")
        continue
    if palette.startswith("meadow with") and c != found[name.replace(" with a missing file", "")]:
        failures.append(f"{name}: the palette is lost")
    water = [c["waterTop"], c["waterMid"], c["waterBottom"]]
    pairs = [("text", water, 7), ("dimmed", water, 4.5), ("link", water, 4.5), ("controlBorder", water, 3),
             ("glassEdge", water, 3), ("focusRing", water, 3), ("textOnAccent", [c["primary"]], 4.5),
             ("toggleOn", [c["waterMid"]], 3)]
    if ":" in palette:
        pairs += [("primary", water, 3), ("secondaryGel", water, 3), ("orbNormal", [c["waterMid"]], 3)]
        if c["primary"] == found["clear-sky/" + name.split("/")[1]]["primary"]:
            failures.append(f"{name}: the wallpaper palette is not applied")
    for token, backgrounds, minimum in pairs:
        ratio = min(contrast(c[token], b) for b in backgrounds)
        if ratio < worst.get(token, (99, ""))[0]:
            worst[token] = (ratio, name)
        if ratio < minimum:
            failures.append(f"{name}: {token} {c[token]} has {ratio:.2f}, needs {minimum}")
for token, (ratio, name) in worst.items():
    print(f"{token:14} {ratio:5.2f}  {name}")
if failures:
    print("theme-colours failed:\n  " + "\n  ".join(failures))
    sys.exit(1)
print(f"theme-colours: ok, {len(found)} variants")
