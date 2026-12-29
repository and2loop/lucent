# SPDX-License-Identifier: GPL-3.0-or-later
"""Shared start-up of the Python helpers: data directory, site settings, PATH, language."""
import os
import re


def share_dir(script):
    """$LUCENT_SHARE_DIR, else the data directory next to the script's bin/."""
    chosen = os.environ.get("LUCENT_SHARE_DIR")
    return chosen or os.path.join(os.path.dirname(os.path.dirname(os.path.realpath(script))), "share/lucent")


def load_site(share):
    """KEY='value' lines written at install time. The environment wins."""
    try:
        with open(os.path.join(share, "lucent.env"), encoding="utf-8") as stream:
            for key, value in re.findall(r"^(LUCENT_\w+)='(.*)'$", stream.read(), re.M):
                os.environ.setdefault(key, value.replace("'\\''", "'"))
    except OSError:
        pass


def start(script):
    """Load the site settings and put Lucent's commands and tools first in PATH."""
    share = share_dir(script)
    load_site(share)
    path = os.environ.get("PATH", "/usr/local/bin:/usr/bin:/bin")
    os.environ.setdefault("LUCENT_USER_PATH", path)
    here = os.path.dirname(os.path.realpath(script))
    if here not in path.split(":"):
        tools = os.environ.get("LUCENT_TOOLS_PATH", "")
        os.environ["PATH"] = ":".join(p for p in (here, tools, path) if p)
    return share


def user_environment():
    """What an application of the user should see: its own PATH and nothing of Lucent's."""
    env = {k: v for k, v in os.environ.items() if not k.startswith("LUCENT_") and k != "QS_ICON_THEME"}
    env["PATH"] = os.environ.get("LUCENT_USER_PATH", os.environ.get("PATH", ""))
    return env


def tx(es, en):
    """The text in the interface language."""
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
    folder = os.environ.get("LUCENT_DIR") or os.path.join(config, "lucent")
    try:
        with open(os.path.join(folder, "lang"), encoding="utf-8") as saved:
            language = saved.read().strip().lower()
    except (OSError, UnicodeError):
        language = ""
    if language not in ("es", "en"):
        locale = os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or ""
        language = locale.lower()[:2]
    return es if language == "es" else en
