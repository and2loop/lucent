# SPDX-License-Identifier: GPL-3.0-or-later
"""Exercise lucent-config against stub tools: two displays, idle timers, default apps."""
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

SCRIPT = sys.argv[1]
root = pathlib.Path(tempfile.mkdtemp())
log = root / "calls"
state_file = root / "outputs-live.json"


def stub(name, body):
    path = root / name
    path.write_text(f"#!{sys.executable}\nimport json, os, sys\n{body}\n")
    path.chmod(0o755)
    return str(path)


def output(name, x, active=True):
    return {"name": name, "modes": [{"width": 1920, "height": 1080, "refresh_rate": 60000}],
            "current_mode": 0 if active else None,
            "logical": {"x": x, "y": 0, "width": 1920, "height": 1080, "scale": 1} if active else None}


def outputs(**active):
    state_file.write_text(json.dumps({"eDP-1": output("eDP-1", 0, active.get("internal", True)),
                                      "DP-1": output("DP-1", 1920, active.get("external", True))}))


niri = stub("niri", f"""
a = sys.argv[1:]
if a[0] == "validate":
    os.execv({shutil.which("niri")!r}, ["niri", *a])
if a[:3] == ["msg", "--json", "outputs"]:
    print(open({str(state_file)!r}).read())
else:
    open({str(log)!r}, "a").write(" ".join(a) + "\\n")
    if a[:2] == ["msg", "output"] and a[3] in ("scale", "transform") and not os.path.exists({str(root / "refuse")!r}):
        live = json.load(open({str(state_file)!r}))
        live[a[2]]["logical"][a[3]] = float(a[4]) if a[3] == "scale" else a[4]
        json.dump(live, open({str(state_file)!r}, "w"))
""")
record = f"open({str(log)!r}, 'a').write(os.path.basename(sys.argv[0]) + ' ' + ' '.join(sys.argv[1:]) + '\\n')"
env = {
    "HOME": str(root), "PATH": os.environ["PATH"], "LUCENT_DIR": str(root / "lucent"),
    "XDG_DATA_HOME": str(root / "data"), "XDG_DATA_DIRS": str(root / "none"),
    "XDG_CONFIG_HOME": str(root / "config"), "LUCENT_POWER_SUPPLY": str(root / "power"),
    "LUCENT_TOOL_NIRI": niri, "LUCENT_TOOL_SYSTEMCTL": stub("systemctl", record),
    "LUCENT_TOOL_XDG_MIME": stub("xdg-mime", record),
    # The real one is absent in the sandbox and only consulted with the lid closed.
    "LUCENT_TOOL_SYSTEMD_INHIBIT": stub("systemd-inhibit", record),
}
conf = root / "lucent"
failures = []


def call(*args):
    return subprocess.run([sys.executable, "-I", SCRIPT, *args], env=env, capture_output=True, text=True)


def check(label, condition, detail=""):
    print(("ok   " if condition else "FAIL ") + label)
    if not condition:
        failures.append(f"{label} {detail}")


def calls():
    text = log.read_text() if log.exists() else ""
    log.unlink(missing_ok=True)
    return text


outputs()
for side, expected in (("left", "DP-1 position set -- 1920 0"), ("right", "eDP-1 position set -- 1920 0"),
                       ("above", "DP-1 position set -- 0 1080"), ("below", "eDP-1 position set -- 0 1080")):
    result = call("outputs", "set", "eDP-1", "arrange", side)
    seen = calls()
    check(f"arrange {side}", result.returncode == 0 and expected in seen, result.stderr + seen)
check("positions persisted", 'position x=0 y=1080' in (conf / "outputs.kdl").read_text())
check("disable a second display", call("outputs", "set", "DP-1", "enabled", "off").returncode == 0)
check("off persisted", "    off\n" in (conf / "outputs.kdl").read_text())
outputs(external=False)
result = call("outputs", "set", "eDP-1", "enabled", "off")
check("last display is protected", result.returncode != 0 and "last active" in result.stderr)
calls()
outputs(internal=False, external=False)
call("outputs", "rescue")
check("rescue lights the displays", "msg output eDP-1 on" in calls())
check("rescue forgets off", "off" not in (conf / "outputs.kdl").read_text())
check("unknown mode rejected", call("outputs", "set", "eDP-1", "mode", "1x1@1.000").returncode != 0)

outputs()
before = (conf / "outputs.kdl").read_text()
result = call("outputs", "try", "eDP-1", "scale", "1.5")
check("trial applies live", result.returncode == 0 and "msg output eDP-1 scale 1.5" in calls(), result.stderr)
check("trial is not written", (conf / "outputs.kdl").read_text() == before)
check("keep writes it", call("outputs", "keep", "eDP-1", "scale", "1.5").returncode == 0
      and "scale 1.5" in (conf / "outputs.kdl").read_text())
(root / "refuse").touch()
result = call("outputs", "try", "eDP-1", "scale", "2")
check("ignored change is reported", result.returncode != 0 and "did not apply" in result.stderr, result.stderr)
(root / "refuse").unlink()
calls()

call("idle", "set", "suspend_battery", "15")
check("idle restart", "systemctl --user try-restart lucent-idle.service" in calls())
for name, status in (("BAT0", "Discharging"), ("BAT0", "Charging")):
    supply = root / "power" / name
    supply.mkdir(parents=True, exist_ok=True)
    (supply / "type").write_text("Battery\n")
    (supply / "status").write_text(status + "\n")
    call("idle", "suspend")
    check(f"suspend while {status.lower()}", ("systemctl suspend" in calls()) == (status == "Discharging"))

apps = root / "data/applications"
apps.mkdir(parents=True)
for name, mime in (("viewer", "image/png;image/jpeg;"), ("player", "video/mp4;")):
    (apps / f"{name}.desktop").write_text(
        f"[Desktop Entry]\nType=Application\nName={name}\nExec=true %f\nMimeType={mime}\n")
check("image handler", call("apps", "set", "images", "viewer").returncode == 0)
check("image mime types", "viewer.desktop image/png image/jpeg" in calls())
check("video handler", call("apps", "set", "video", "player").returncode == 0)
listed = json.loads(call("apps", "list", "en").stdout)
check("discovery", [o["id"] for o in listed["video"]["options"]] == ["player"]
      and listed["video"]["current"] == "player" and listed["browser"]["options"] == [])

listing = root / "config/mimeapps.list"
listing.parent.mkdir(parents=True, exist_ok=True)
for label, prepare in (("managed link", lambda: listing.symlink_to(os.path.realpath(sys.executable))),
                       ("read-only file", lambda: (listing.write_text(""), listing.chmod(0o444)))):
    listing.unlink(missing_ok=True)
    prepare()
    calls()
    result = call("apps", "set", "images", "viewer")
    # root ignores permission bits, so the read-only case only counts for users.
    if label == "read-only file" and os.getuid() == 0:
        continue
    check(f"mimeapps {label}", result.returncode != 0 and "mimeapps-readonly" in result.stderr
          and "xdg-mime" not in calls(), result.stderr)

shutil.rmtree(root)
if failures:
    sys.exit("\n".join(failures))
