# SPDX-License-Identifier: GPL-3.0-or-later
"""An update must never lose or break what the user chose in ~/.config/lucent.

Usage: upgrade-safety.py <activation script> <lucent-migrate> <lucent-mode>
"""
import json
import os
import pathlib
import subprocess
import sys
import tempfile

ACTIVATION, MIGRATE, MODE = sys.argv[1:]
OLD = "/nix/store/00000000000000000000000000000000-old-lucent"
failures = []
# The user's own picture has to exist, or the default stands in for it.
PICTURE = str(pathlib.Path(tempfile.mkdtemp()) / "sea.jpg")
pathlib.Path(PICTURE).write_bytes(b"jpg")

NOTE = {"id": "a1", "date": "2030-01-16", "text": "Dentist", "hour": "09:30", "isDone": False,
        "notified": True, "from-the-future": 1}
PIN = {"id": "0123456789abcdef", "text": "a@b", "mime": "text/plain"}


def check(name, condition):
    if not condition:
        failures.append(name)


def session(files, links=(), state=()):
    """A home with those files, updated: activation, then two logins' worth of start-up."""
    home = pathlib.Path(tempfile.mkdtemp())
    conf = home / ".config/lucent"
    conf.mkdir(parents=True)
    for name, text in files.items():
        (conf / name).write_text(text)
    for name in links:
        (conf / name).symlink_to(f"{OLD}/{name}")
    for name, text in dict(state).items():
        path = home / ".local/state/lucent" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)
    env = {"HOME": str(home), "PATH": os.environ["PATH"], "XDG_RUNTIME_DIR": str(home),
           "LUCENT_ONLY_STATE": "1", "LUCENT_NOW": "2030-01-15 12:00"}

    def run(*args):
        result = subprocess.run(args, env=env, capture_output=True, text=True)
        check(f"{' '.join(map(os.path.basename, args))}: exit {result.returncode} {result.stderr.strip()}",
              result.returncode == 0)
        return result.stdout.strip()

    def start():
        run("bash", "-eu", "-c", 'run() { "$@"; }; . "$0"', ACTIVATION)
        run(MIGRATE)
        run(MODE, "apply")

    start()
    first = snapshot(conf)
    start()
    check("a second start-up changes nothing", snapshot(conf) == first)
    for name, content in first.items():
        check(f"{name}: store path left behind", "/nix/store/" not in content)
    return conf, first, run


def snapshot(conf):
    """Every file, following nothing: a link would show its target."""
    return {str(p.relative_to(conf)): os.readlink(p) if p.is_symlink() else p.read_text()
            for p in conf.rglob("*") if p.is_file() or p.is_symlink()}


def personal(home_picture):
    """One non-default value for every file Lucent keeps."""
    flags = ("reduce-motion", "reduce-transparency", "no-window-animations", "no-shaders", "no-sounds",
             "no-hover", "no-disturb", "dnd-on-cast", "lockscreen-no-cover", "weather-ip")
    files = {name: "1\n" for name in flags}
    files.update({
        "mode": "night\n",
        "override": "2030-01-15:day night\n",
        "palette": "nebula\n",
        "bar": "edge\n",
        "lang": "es\n",
        "text-scale": "1.3\n",
        "glass-clarity": "0.4\n",
        "clock": "12\n",
        "week-start": "0\n",
        "units": "imperial\n",
        "night-temperature": "3500\n",
        "display-side": "left\n",
        "emojis-recent": "[\"x\"]\n",
        "display-views": "eDP-1 mirror\n",
        "wallpaper-day": home_picture + "\n",
        "wallpaper-night": "builtin:night\n",
        "outputs.json": '{"eDP-1": {"scale": "1.25", "from-the-future": true}}\n',
        "outputs.kdl": 'output "eDP-1" {\n    scale 1.25\n}\n',
        "input.json": '{"layout": "es", "from-the-future": 1}\n',
        "input.kdl": 'input {\n    keyboard {\n        xkb {\n            layout "es"\n        }\n    }\n}\n',
        "user.kdl": "prefer-no-csd\n",
        "idle.conf": "lock=10\nscreen_off=15\nsuspend_battery=30\nfrom_the_future=1\n",
        "clipboard.conf": "expiry=30d\n",
        "defaults.json": '{"browser": {"id": "org.example.Browser"}, "from-the-future": 1}\n',
        "weather.json": '{"lat": 1.5, "lon": 2.5, "label": "Somewhere", "from-the-future": 1}\n',
        "weather-cache.json": '{"t": 0}\n',
        "agenda.json": json.dumps({"version": 1, "notes": [NOTE]}),
        "clipboard-pinned.json": json.dumps([PIN]),
        "schema-version": "2\n",
    })
    return files


# Everything customised and already valid: it must come through byte for byte.
mine = personal(PICTURE)
conf, after, _ = session(mine)
for name, content in mine.items():
    check(f"{name}: changed to {after.get(name)!r}", after.get(name) == content)

# The palette taken from the wallpaper: kept, with its colours made again if they are missing,
# damaged or from another picture.
for left in (None, "", "{broken", '{"schema": 0}'):
    files = {"palette": "wallpaper\n", "mode": "day\n", "schema-version": "2\n"}
    if left is not None:
        files["dynamic-palette.json"] = left
    conf, after, run = session(files)
    check(f"wallpaper palette kept: {after.get('palette')!r}", after.get("palette") == "wallpaper\n")
    colours = json.loads(after.get("dynamic-palette.json") or "{}")
    check(f"colours of the wallpaper made again over {left!r}", colours.get("schema") == 1 and colours.get("mode") == "day")
    check("the border takes them", "active-gradient" in after.get("border.kdl", "")
          and after["border.kdl"] != session({"palette": "clear-sky\n", "mode": "day\n"})[1]["border.kdl"])
    check("the session menu takes them", colours.get("schema") == 1 and "wlogout/style.css" in after)
    first = after["dynamic-palette.json"]
    (conf / "wallpaper-day").write_text("builtin:valencia-day\n")
    run(MODE, "wallpaper")
    check("another wallpaper gives other colours", (conf / "dynamic-palette.json").read_text() != first)
    if left is None:
        run(MODE, "night")
        check("and so does the night", json.loads((conf / "dynamic-palette.json").read_text())["mode"] == "night")

# Left by an older Lucent: store paths, the single "wallpaper" file and full application records.
old = personal(PICTURE)
del old["schema-version"]
old.update({
    "wallpaper": PICTURE + "\n",
    "wallpaper-night": f"{OLD}/valencia-night.jpg\n",
    "defaults.json": json.dumps({"browser": {"id": "org.example.Browser", "name": "Browser",
                                             "command": [f"{OLD}/bin/browser"], "icon": f"{OLD}/icon.png",
                                             "terminal": False}}),
})
# The generated includes used to be links, left dangling once the old system is collected.
conf, after, run = session(old, links=("border.kdl", "animations.kdl"))
for name in ("border.kdl", "animations.kdl"):
    check(f"{name}: rewritten as a file", (conf / name).is_file() and not (conf / name).is_symlink())
changed = {"wallpaper", "wallpaper-night", "defaults.json"}
for name, content in old.items():
    if name not in changed:
        check(f"{name}: changed to {after.get(name)!r}", after.get(name) == content)
check("legacy wallpaper file is gone", "wallpaper" not in after)
check("schema version written", after.get("schema-version") == "2\n")
check("old night picture became its identifier", after.get("wallpaper-night") == "builtin:valencia-night\n")
chosen = json.loads(after["defaults.json"])["browser"]
check("default application kept", chosen == {"id": "org.example.Browser", "name": "Browser", "terminal": False})
night = run(MODE, "resolve", "night")
check(f"night picture resolves to a file: {night}", night.endswith("valencia-night.jpg") and os.path.isfile(night))
check("own day picture kept", run(MODE, "resolve", "day") == PICTURE)

# Only the single file, pointing into the store: it fills both slots, once.
conf, after, run = session({"wallpaper": f"{OLD}/valencia-night.jpg\n"})
check("single store wallpaper migrated to both slots",
      after.get("wallpaper-day") == after.get("wallpaper-night") == "builtin:valencia-night\n")

# A new user: nothing is chosen, so the shipped pictures apply.
conf, after, run = session({})
day, night = run(MODE, "resolve", "day"), run(MODE, "resolve", "night")
check(f"default day picture: {day}", day.endswith("day.jpg") and "valencia" not in day and os.path.isfile(day))
check(f"default night picture: {night}", night.endswith("valencia-night.jpg") and os.path.isfile(night))

# Schema 1 used other names for some files and fields; nothing in them may be lost.
renamed = {"lockscreen-sin-heading": "lockscreen-no-cover", "screenList-views": "display-views",
           "clipboard-fixedOnes.json": "clipboard-pinned.json"}
older = personal(PICTURE)
older["palette"] = "wallpaper\n"  # no palette file is touched by the renaming
for name, current in renamed.items():
    older[name] = older.pop(current)
older["schema-version"] = "1\n"
older["agenda.json"] = json.dumps({"version": 1, "notes": [
    {"id": "a1", "dateText": "2030-01-16", "caption": "Dentist", "hour": "09:30", "isDone": False,
     "warned": True, "from-the-future": 1}]})
older["clipboard-fixedOnes.json"] = json.dumps([{"id": PIN["id"], "caption": PIN["text"], "mime": PIN["mime"]}])
conf, after, _ = session(older, state={"dock.json": '{"version": 1, "pinnedOnes": ["foot", "firefox"]}\n'})
for name, current in renamed.items():
    check(f"{name}: still there", name not in after)
    if not current.endswith(".json"):
        check(f"{current}: {after.get(current)!r}", after.get(current) == older[name])
check("agenda notes migrated", json.loads(after["agenda.json"]) == {"version": 1, "notes": [NOTE]})
check("pinned clipboard entries migrated", json.loads(after["clipboard-pinned.json"]) == [PIN])
dock = json.loads((conf.parents[1] / ".local/state/lucent/dock.json").read_text())
check("dock pins migrated", dock == {"version": 1, "pinned": ["foot", "firefox"]})
check("schema version raised", after.get("schema-version") == "2\n")
for name, content in older.items():
    if name not in renamed and name not in ("schema-version", "agenda.json"):
        check(f"{name}: changed to {after.get(name)!r}", after.get(name) == content)

# With both names present the current file wins, and the offered displays are joined.
conf, after, _ = session({"lockscreen-sin-heading": "1\n", "lockscreen-no-cover": "0\n",
                          "screenList-views": "A\nB\n", "display-views": "B\nC\n"})
check("the current file wins", after.get("lockscreen-no-cover") == "0\n" and "lockscreen-sin-heading" not in after)
check("offered displays joined", after.get("display-views") == "B\nC\nA\n")

# A damaged file is left for the shell to back up, and the others are still migrated.
home = pathlib.Path(tempfile.mkdtemp())
(home / ".config/lucent").mkdir(parents=True)
(home / ".config/lucent/agenda.json").write_text("{broken")
(home / ".config/lucent/lockscreen-sin-heading").write_text("1\n")
broken = subprocess.run([MIGRATE], env={"HOME": str(home), "PATH": os.environ["PATH"]}, capture_output=True)
check("a damaged file is reported", broken.returncode == 1)
check("a damaged file is kept", (home / ".config/lucent/agenda.json").read_text() == "{broken")
check("the others are migrated", (home / ".config/lucent/lockscreen-no-cover").exists())

if failures:
    print("upgrade-safety failed:\n  " + "\n  ".join(failures))
    sys.exit(1)
print("upgrade-safety: ok")
