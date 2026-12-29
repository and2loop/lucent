# SPDX-License-Identifier: GPL-3.0-or-later
"""Every program Lucent starts is declared in nix/package.nix and in install.sh, and works from there.

Usage: declared-tools.py <source> <package>. Needs shfmt, which gives the syntax tree of the scripts.
"""
import ast
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

SOURCE, PACKAGE = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
BUILTINS = set(subprocess.run(["bash", "-c", "compgen -bk"], capture_output=True, text=True, check=True).stdout.split())
# Commands that start another one: how many of their own words come before it.
WRAPPERS = {"exec": 0, "nohup": 0, "setsid": 0, "timeout": 1, "env": 0, "lucent-run": 0}
# In every distribution with a desktop, or in a package install.sh asks for under
# the name of another command.
BASE = set("""awk basename cat chmod cksum cmp cp cut date dirname env du find getent grep head id install ln ls mkdir
mktemp mv nohup od paste pgrep pkill ps readlink realpath rm rmdir sed seq sh sha256sum sleep sort stat stdbuf tail tee timeout
touch tr true uname uniq wc xargs busctl journalctl loginctl systemctl systemd-inhibit systemd-notify systemd-run
setpriv setsid gdbus gio wl-paste ffmpeg xdg-mime xdg-settings bash""".split())
failures, used = [], {}


def use(name, where):
    if name and "/" not in name and name not in BUILTINS:
        used.setdefault(name, set()).add(where)


# Shell -------------------------------------------------------------------------

def nodes(tree):
    if isinstance(tree, dict):
        yield tree
        tree = list(tree.values())
    if isinstance(tree, list):
        for branch in tree:
            yield from nodes(branch)


def literal(word):
    text = ""
    for part in word.get("Parts", ()):
        kind = part.get("Type")
        if kind == "DblQuoted":
            inner = literal(part)
            if inner is None:
                return None
            text += inner
        elif kind in ("Lit", "SglQuoted"):
            text += part.get("Value", "")
        else:
            return None
    return text


def shell_commands(path, functions):
    tree = json.loads(subprocess.run(["shfmt", "-ln", "bash", "--to-json"], stdin=open(path, "rb"),
                                     capture_output=True, check=True).stdout)
    functions = functions | {n["Name"]["Value"] for n in nodes(tree) if n.get("Type") == "FuncDecl"}
    for node in nodes(tree):
        words = [literal(w) for w in node.get("Args") or ()] if node.get("Type") == "CallExpr" else []
        while words:
            name = words.pop(0)
            if name not in functions:
                use(name, path.name)
            if name not in WRAPPERS:
                break
            own = WRAPPERS[name]
            while words and (own or (words[0] and (words[0].startswith("-") or "=" in words[0]))):
                option = words.pop(0) or ""
                if option in ("-u", "-k", "-s"):  # with a value of its own
                    words = words[1:]
                elif not option.startswith("-") and "=" not in option:
                    own -= 1
    return functions


# Python and the rest -------------------------------------------------------------

def python_commands(path):
    for node in ast.walk(ast.parse(path.read_text(encoding="utf-8"))):
        if not isinstance(node, ast.Call):
            continue
        called = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
        first = node.args[0] if node.args else None
        if isinstance(first, (ast.List, ast.Tuple)) and first.elts:
            first = first.elts[0]
        if called in ("tool", "run", "Popen", "check_output", "check_call", "call") and isinstance(first, ast.Constant):
            use(str(first.value), path.name)


common = shell_commands(SOURCE / "lib/common.sh", set())
for script in sorted((SOURCE / "bin").iterdir()):
    line = script.read_bytes().split(b"\n", 1)[0]
    if b"bash" in line:
        shell_commands(script, common)
    elif b"python" in line:
        python_commands(script)
    else:
        failures.append(f"{script.name} is neither bash nor python")
for unit in (SOURCE / "systemd/user").rglob("*.in"):
    for line in re.findall(r"^Exec\w+=-?@BINDIR@/lucent-run (\S+)", unit.read_text(), re.M):
        use(line, unit.name)
# The shell keeps the names of its programs in one place.
system = (SOURCE / "shell/Paths.qml").read_text().partition("// System tools")[2].partition("\n\n")[0]
for name in re.findall(r': "([\w-]+)"$', system, re.M):
    use(name, "Paths.qml")

# 1. Declared for Nix: found with nothing but the package's own PATH.
site = (PACKAGE / "share/lucent/lucent.env").read_text()
tools = re.search(r"^LUCENT_TOOLS_PATH='(.*)'$", site, re.M).group(1)
for name, where in sorted(used.items()):
    if not shutil.which(name, path=f"{PACKAGE}/bin:{tools}"):
        failures.append(f"{name} ({', '.join(sorted(where))}) is not in `tools` of nix/package.nix")

# ... and for every other distribution.
table = set(re.findall(r"^([\w-]+)\|[bro]\|", (SOURCE / "install.sh").read_text(), re.M))
for name, where in sorted(used.items()):
    if name not in table | BASE and not name.startswith("lucent-"):
        failures.append(f"{name} ({', '.join(sorted(where))}) is not in the dependencies of install.sh")
for name in ("xkbcli", "lspci", "cmp", "niri", "swaybg", "wlogout", "xdg-mime"):
    if name not in used:
        failures.append(f"this check no longer sees that {name} is used")

# 2. What Settings runs, with the PATH the package gives and no other.
home = pathlib.Path(tempfile.mkdtemp())
stub = home / "stub"
stub.mkdir()


def settings(*args, **more):
    result = subprocess.run([PACKAGE / "bin/lucent-config", *args], capture_output=True, text=True, timeout=60,
                            env={"HOME": str(home), "PATH": "/nowhere", "XDG_RUNTIME_DIR": str(home), **more})
    if result.returncode:
        failures.append(f"lucent-config {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout


settings("input", "set", "layout", "es")
written = home / ".config/lucent/input.kdl"
if not written.is_file() or 'layout "es"' not in written.read_text():
    failures.append("the keyboard layout was not written")


def fake_lspci(name, body):
    path = stub / name
    path.write_text(f"#!{shutil.which('bash')}\n{body}\n")
    path.chmod(0o755)
    return str(path)


card = fake_lspci("card", """echo '00:02.0 "VGA compatible controller" "Intel Corporation" "Iris Xe Graphics" -r0c'""")
for name, lspci, expected in (("as packaged", None, None), ("with a card", card, "Intel Iris Xe Graphics"),
                              ("missing", "/nowhere/lspci", "—"), ("failing", fake_lspci("bad", "exit 1"), "—")):
    try:
        about = json.loads(settings("about", **({"LUCENT_TOOL_LSPCI": lspci} if lspci else {})))
    except ValueError:
        failures.append(f"about, lspci {name}: nothing printed")
        continue
    empty = [k for k in ("lucent", "niri", "kernel", "cpu", "gpu", "ram") if not about[k]]
    if empty or (expected and about["gpu"] != expected):
        failures.append(f"about, lspci {name}: {empty or about['gpu']}")

if failures:
    sys.exit("declared-tools failed:\n  " + "\n  ".join(failures))
print(f"declared-tools: ok, {len(used)} programs")
