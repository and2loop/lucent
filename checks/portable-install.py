# SPDX-License-Identifier: GPL-3.0-or-later
"""The core installs, works and uninstalls on a distribution that is not NixOS.

Usage: portable-install.py SOURCE [RUNNABLE_SOURCE]

RUNNABLE_SOURCE is a copy whose #! lines work where this runs (the Nix sandbox
has no /usr/bin/env). SOURCE itself is only searched for store paths.
"""
import concurrent.futures
import json
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

SOURCE = pathlib.Path(sys.argv[1]).resolve()
RUNNABLE = pathlib.Path(sys.argv[-1]).resolve()
BASH = shutil.which("bash")
FORMER = 'layout {\n    gaps 7\n}\nbinds {\n    Mod+Q { close-window; }\n}\n'
failures = []


def check(name, condition):
    if not condition:
        failures.append(name)


def tree(folder):
    return {str(p.relative_to(folder)): os.readlink(p) if p.is_symlink() else p.read_bytes()
            for p in folder.rglob("*")
            if (p.is_file() or p.is_symlink()) and "fontconfig" not in p.parts}  # fc-list writes its cache


def script(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text("#!" + BASH + "\n" + text)
    path.chmod(0o755)


def folders(folder):
    return {str(p.relative_to(folder)) for p in folder.rglob("*") if p.is_dir()}


# dconf without a session bus: one file per key.
DCONF = """key=$DCONF_FILES/${2//\\//_}
case $1 in
  read) if [ -e "$key" ]; then cat -- "$key"; fi ;;
  write) printf '%s\\n' "$3" >"$key" ;;
  reset) rm -f -- "$key" ;;
esac
"""
BUTTONS = "/org/gnome/desktop/wm/preferences/button-layout"
INTERFACE = "/org/gnome/desktop/interface/"


class Home:
    def __init__(self):
        self.root = pathlib.Path(tempfile.mkdtemp())
        self.home = self.root / "home"
        self.prefix = self.root / "opt/lucent"
        self.niri = self.home / ".config/niri/config.kdl"
        self.conf = self.home / ".config/lucent"
        (self.root / "run").mkdir(mode=0o700)
        self.home.mkdir()
        self.tools = self.root / "tools"
        self.dconf_files = self.root / "dconf"
        self.dconf_files.mkdir()
        script(self.tools / "dconf", DCONF)
        self.quickshell("0.3.0")
        self.env = {"HOME": str(self.home), "PATH": f"{self.tools}:{os.environ['PATH']}",
                    "DCONF_FILES": str(self.dconf_files), "XDG_RUNTIME_DIR": str(self.root / "run"),
                    "LANG": "C.UTF-8", "LUCENT_TEST_INSTALL": "1", "LUCENT_ONLY_STATE": "1"}

    def run(self, *args, code=0):
        result = subprocess.run([str(a) for a in args], env=self.env, capture_output=True, text=True,
                                stdin=subprocess.DEVNULL)
        if code is not None and result.returncode != code:
            # What follows in this scenario would only fail for the same reason.
            raise RuntimeError(f"{' '.join(str(a) for a in args[:4])}: exit {result.returncode}, expected {code}\n"
                               f"{result.stdout[-1500:]}{result.stderr[-1500:]}")
        return result.stdout + result.stderr

    def quickshell(self, version):
        script(self.tools / "quickshell", f"echo 'Quickshell {version}, revision 0, distributed by: test'\n")

    def dconf(self, key, *value):
        path = self.dconf_files / key.replace("/", "_")
        if value:
            path.write_text(value[0] + "\n")
        return path.read_text().strip() if path.exists() else None

    def session(self, *steps):
        """Commands of a real Niri session: unlike the others, they change the look."""
        only_state = self.env.pop("LUCENT_ONLY_STATE")
        self.env["XDG_CURRENT_DESKTOP"] = "niri"
        for step in steps:
            self.run(self.prefix / "bin" / step[0], *step[1:])
        self.env["LUCENT_ONLY_STATE"] = only_state
        del self.env["XDG_CURRENT_DESKTOP"]

    def look(self):
        """Everything other desktops read: dconf, GTK, Qt and Dolphin."""
        config = self.home / ".config"
        places = [config / n for n in ("gtk-3.0", "gtk-4.0", "qt6ct", "Kvantum/kvantum.kvconfig", "dolphinrc",
                                       "dolphinrc.before-lucent", "environment.d")]
        found = {n: c for n, c in tree(self.home).items()
                 if any(str(self.home / n).startswith(str(p)) for p in places)}
        return found, tree(self.dconf_files)

    def install(self, *options, code=0):
        return self.run(RUNNABLE / "install.sh", *options, code=code)

    def valid(self, when):
        result = subprocess.run(["niri", "validate", "-c", self.niri], env=self.env, capture_output=True, text=True)
        check(f"niri rejects the configuration {when}: {result.stderr[-800:]}", result.returncode == 0)


PAPIRUS = "[Settings]\ngtk-icon-theme-name=Papirus\ngtk-font-name=Cantarell 11\n"
ENTER = [("lucent-session-restore", "save"), ("lucent-window-buttons",), ("lucent-mode", "night")]


def stock_gnome():
    """GNOME as it comes, where nothing says how the window buttons go, with another icon theme."""
    home = Home()
    gtk3 = home.home / ".config/gtk-3.0/settings.ini"
    gtk3.parent.mkdir(parents=True)
    gtk3.write_text(PAPIRUS)
    home.dconf(INTERFACE + "icon-theme", "'Papirus'")
    home.dconf(INTERFACE + "font-name", "''")  # empty is not the same as unset
    return home


def distribution_dolphin(home):
    """The files of the Dolphin package. Returns their XDG data directory."""
    share = home.root / "usr/share"
    for name, text in {"applications/org.kde.dolphin.desktop": "[Desktop Entry]\nName=Dolphin\nExec=dolphin %u\n",
                       "dbus-1/services/org.kde.dolphin.FileManager1.service":
                           "[D-BUS Service]\nName=org.freedesktop.FileManager1\nExec=/usr/bin/dolphin --daemon\n"
                           "SystemdService=plasma-dolphin.service\n"}.items():
        (share / name).parent.mkdir(parents=True, exist_ok=True)
        (share / name).write_text(text)
    return share


# Nothing in the core knows about the Nix store.
for name in ("bin", "lib", "shell", "niri", "systemd", "config", "sddm", "tools", "palette", "kvantum",
             "wlogout", "install.sh", "uninstall.sh"):
    path = SOURCE / name
    for file in [path] if path.is_file() else [p for p in path.rglob("*") if p.is_file()]:
        check(f"/nix/store/ in {file.relative_to(SOURCE)}", b"/nix/store/" not in file.read_bytes())

def over_a_configuration():
    """Over an existing Niri configuration."""
    one = Home()
    one.niri.parent.mkdir(parents=True)
    one.niri.write_text(FORMER)
    before = tree(one.home)
    one.install("--dry-run", "--no-sddm", "--prefix", one.prefix)
    after = tree(one.home)
    check(f"--dry-run changed the home directory: {sorted(k for k in {**before, **after} if before.get(k) != after.get(k))}", after == before)
    check("--dry-run wrote to the prefix", not one.prefix.exists())

    one.install("--no-sddm", "--prefix", one.prefix, "--keyboard", "es:nodeadkeys", "--clock-format", "24h")
    one.valid("after installing")
    text = one.niri.read_text()
    check("the installed configuration is not Lucent's", "Lucent" in text and str(one.prefix) in text)
    check("keyboard layout not applied", 'layout "es"' in text and 'variant "nodeadkeys"' in text)
    check("a placeholder was left", "@BINDIR@" not in text and "@SHAREDIR@" not in text)
    for name, content in tree(one.prefix).items():
        # The scripts' #! lines may have been rewritten to run in the Nix sandbox.
        if isinstance(content, bytes):
            content = content.partition(b"\n")[2] if content.startswith(b"#!") else content
            check(f"/nix/store/ in the installed {name}", b"/nix/store/" not in content)
    for unit in (one.home / ".config/systemd/user").rglob("*"):
        if unit.is_symlink():
            check(f"broken link {unit.name}", unit.exists())
    check("the shell is not started with the session",
          (one.home / ".config/systemd/user/graphical-session.target.wants/lucent-shell.service").exists())

    one.run(one.prefix / "bin/lucent-migrate")
    mode = one.prefix / "bin/lucent-mode"
    one.run(mode, "day")
    check("lucent-mode day", (one.conf / "mode").read_text() == "day\n")
    day = (one.conf / "border.kdl").read_text()
    one.run(mode, "night")
    check("lucent-mode night", (one.conf / "mode").read_text() == "night\n")
    check("the border does not follow the mode", (one.conf / "border.kdl").read_text() != day)
    picture = one.run(mode, "resolve", "night").strip()
    check(f"night picture: {picture}", picture == f"{one.prefix}/share/lucent/wallpapers/valencia-night.jpg"
          and os.path.isfile(picture))

    # The palette taken from the wallpaper, and its fallback when the picture cannot be read.
    (one.conf / "palette").write_text("wallpaper\n")
    said = one.run(mode, "resync")
    dynamic = one.conf / "dynamic-palette.json"
    night = (one.conf / "border.kdl").read_text()
    check(f"no palette from the wallpaper: {said}", dynamic.exists() and json.loads(dynamic.read_text())["mode"] == "night")
    check("the border ignores the wallpaper", night != (one.prefix / "share/lucent/borders/clear-sky-night.kdl").read_text())
    themes = one.home / ".local/share/lucent/kvantum/LucentAB-wallpaper-night"
    check("no Kvantum theme from the wallpaper", (themes / "LucentAB-wallpaper-night.kvconfig").is_file())
    (one.conf / "wallpaper-night").write_text(f"{one.prefix}/share/lucent/wallpapers/day.jpg\n")
    one.run(mode, "wallpaper")
    check("a new wallpaper leaves the old colours", (one.conf / "border.kdl").read_text() != night)
    one.valid("with the wallpaper palette")
    broken = one.root / "broken.jpg"
    broken.write_bytes(b"\xff\xd8 not a picture")
    (one.conf / "wallpaper-night").write_text(f"{broken}\n")
    one.run(mode, "wallpaper")
    check("a broken picture does not fall back to clear-sky", not dynamic.exists() and (one.conf / "border.kdl").read_text()
          == (one.prefix / "share/lucent/borders/clear-sky-night.kdl").read_text())
    (one.conf / "wallpaper-night").unlink()

    # The session menu follows the language, and its icons travel with it.
    for lang, word in (("es", "Apagar"), ("en", "Shut down")):
        (one.conf / "lang").write_text(lang + "\n")
        one.run(mode, "menu")
        check(f"session menu not in {lang}", word in (one.conf / "wlogout/layout").read_text())
    check("session menu icons", 'url("icons/lock.svg")' in (one.conf / "wlogout/style.css").read_text()
          and (one.conf / "wlogout/icons/lock.svg").is_file())

    # An update keeps every setting, finds the prefix by itself and drops obsolete files.
    (one.conf / "palette").write_text("aurora\n")
    (one.conf / "user.kdl").write_text("prefer-no-csd\n")
    (one.conf / "lockscreen-sin-heading").write_text("1\n")
    stale = one.prefix / "share/lucent/shell/Obsolete.qml"
    stale.write_text("")
    manifest = one.prefix / "share/lucent/manifest"
    manifest.write_text("".join(sorted(manifest.read_text().splitlines(True) + ["share/lucent/shell/Obsolete.qml\n"])))
    one.install("--update", "--no-sddm")
    one.valid("after updating")
    check("--update lost the palette", (one.conf / "palette").read_text() == "aurora\n")
    check("--update lost user.kdl", (one.conf / "user.kdl").read_text() == "prefer-no-csd\n")
    check("--update did not migrate", (one.conf / "lockscreen-no-cover").exists()
          and not (one.conf / "lockscreen-sin-heading").exists())
    check("--update forgot the keyboard layout", 'variant "nodeadkeys"' in one.niri.read_text())
    check("--update left an obsolete file", not stale.exists())
    one.install("--no-sddm", "--prefix", one.root / "elsewhere", code=1)

    # 3. Uninstalling gives the former configuration back.
    settings = tree(one.conf)
    one.run(RUNNABLE / "uninstall.sh")
    check("the former Niri configuration is not back", one.niri.is_file() and one.niri.read_text() == FORMER)
    one.valid("after uninstalling")
    check("uninstalling touched the settings", tree(one.conf) == settings)
    check(f"files left in the prefix: {sorted(tree(one.prefix))[:5]}", not tree(one.prefix))
    left = [n for n in tree(one.home) if n not in before and not n.startswith((".config/lucent/", ".cache/"))
            and not n.startswith(".config/gtk-") and not n.startswith(".local/state/lucent/")]
    check(f"files left in the home directory: {left[:5]}", not left)


def in_home_over_a_link():
    """In ~/.local, with a linked configuration that the user edits afterwards."""
    two = Home()
    two.prefix = two.home / ".local"
    two.niri.parent.mkdir(parents=True)
    dotfiles = two.root / "dotfiles.kdl"
    dotfiles.write_text(FORMER)
    two.niri.symlink_to(dotfiles)
    two.install("--no-sddm")
    two.valid("after installing over a link")
    check("the linked file was modified", dotfiles.read_text() == FORMER)
    two.niri.write_text(two.niri.read_text() + "// mine\n")
    two.run(RUNNABLE / "uninstall.sh", "--purge")
    check("the link is not back", two.niri.is_symlink() and os.readlink(two.niri) == str(dotfiles))
    check("the edited configuration was lost", two.niri.with_name("config.kdl.lucent").exists())
    check("--purge left settings", not two.conf.exists())
    two.valid("after uninstalling over a link")


def dolphin_on_request():
    """Dolphin is themed only on request, through the distribution's own files."""
    three = Home()
    three.env["XDG_DATA_DIRS"] = str(distribution_dolphin(three))
    mine = three.home / ".local/share"
    three.install("--no-sddm", "--prefix", three.prefix)
    check("Dolphin was touched without asking", not (mine / "applications").exists()
          and "niri-dolphin.kdl" not in three.niri.read_text())
    three.install("--update", "--no-sddm", "--dolphin-glass")
    three.valid("with the Dolphin theme")
    wrapper = three.prefix / "share/lucent/kvantum/lucent-dolphin"
    check("niri does not blur behind Dolphin", f'include "{wrapper.with_name("niri-dolphin.kdl")}"' in three.niri.read_text())
    three.install("--update", "--no-sddm")  # the choice is remembered, and wrapping twice changes nothing
    entry = (mine / "applications/org.kde.dolphin.desktop").read_text()
    service = (mine / "dbus-1/services/org.kde.dolphin.FileManager1.service").read_text()
    check(f"desktop entry: {entry}", f"\nExec={wrapper} %u\n" in entry)
    check(f"D-Bus service: {service}", f"\nExec={wrapper} --daemon\n" in service and "SystemdService" not in service)
    three.install("--update", "--no-sddm", "--no-dolphin-glass")
    check("--no-dolphin-glass left files", not list(mine.rglob("org.kde.dolphin*"))
          and "niri-dolphin.kdl" not in three.niri.read_text())
    three.install("--update", "--no-sddm", "--dolphin-glass")
    three.run(RUNNABLE / "uninstall.sh")
    check("uninstalling left the Dolphin files", not list(mine.rglob("org.kde.dolphin*")))


def look_of_stock_gnome():
    """Leaving Niri gives other desktops their look back, and so does uninstalling."""
    four = stock_gnome()
    before, before_folders, stock = tree(four.home), folders(four.home), four.look()
    four.install("--no-sddm", "--prefix", four.prefix)
    check("installing changed the look of other desktops",
          [{k: v for k, v in part.items() if "environment.d" not in k} for part in four.look()] == list(stock))
    conf_d = (four.home / ".config/environment.d/60-lucent.conf").read_text()
    check("a Qt theme for every session in environment.d", "QT_QPA_PLATFORMTHEME" not in conf_d and "XDG_DATA_DIRS" in conf_d)
    niri_environment = four.niri.read_text().partition("\nenvironment {")[2].partition("}")[0]
    check("Niri does not set the Qt theme", 'QT_QPA_PLATFORMTHEME "gtk3"' in niri_environment)
    hidden = (four.home / ".config/autostart/nm-applet.desktop").read_text()
    check("a second network icon in Plasma", "KDE" in hidden.partition("\nNotShowIn=")[2].splitlines()[0].split(";"))
    unit = (four.home / ".config/systemd/user/lucent-appearance.service").read_text()
    check("the end of the session does not restore the look", f"ExecStop={four.prefix}/bin/lucent-session-restore\n" in unit
          and "RemainAfterExit=true" in unit and "ConditionEnvironment=XDG_CURRENT_DESKTOP=niri" in unit)

    installed = four.look()
    four.session(*ENTER)
    check("lucent-mode night did not reach GTK", four.dconf(INTERFACE + "icon-theme") == "'Lucent3D-dark'"
          and four.dconf(BUTTONS) == "':'" and "gtk-application-prefer-dark-theme=true"
          in (four.home / ".config/gtk-3.0/settings.ini").read_text())
    # Adwaita-dark is not part of GTK 3: naming it leaves its dialogs light at night.
    check("night is not Adwaita with a dark preference", four.dconf(INTERFACE + "gtk-theme") == "'Adwaita'"
          and four.dconf(INTERFACE + "color-scheme") == "'prefer-dark'")
    four.session(("lucent-session-restore",))
    check("the look is not the former one after leaving Niri", four.look() == installed)

    # A session that was cut short: the next one must not take Lucent's look for the user's.
    four.session(*ENTER)
    four.session(*ENTER, ("lucent-mode", "day"), ("lucent-session-restore",))
    check("the look is lost after an interrupted session", four.look() == installed)

    # Uninstalling at night, from inside the session.
    four.session(*ENTER)
    four.run(RUNNABLE / "uninstall.sh")
    check("uninstalling leaves window buttons hidden", four.dconf(BUTTONS) is None)
    check("uninstalling does not give the look back", four.look() == stock)
    left = {n for n in tree(four.home) if n not in before and not n.startswith((".config/lucent/", ".cache/"))}
    check(f"files left: {left}", not left)
    left = {n for n in folders(four.home) - before_folders if not n.startswith((".config/lucent", ".cache"))}
    check(f"empty folders left: {left}", left <= {".local", ".local/share", ".local/state"})


def look_with_chosen_values():
    """Values the user had chosen come back exactly, whatever they were."""
    five = Home()
    five.prefix = five.home / ".local"
    five.dconf(BUTTONS, "'close,minimize:appmenu'")
    for name, value in (("color-scheme", "'prefer-dark'"), ("cursor-size", "32"), ("gtk-theme", "''")):
        five.dconf(INTERFACE + name, value)
    gtk4 = five.home / ".config/gtk-4.0"
    gtk4.mkdir(parents=True)
    (gtk4 / "settings.ini").write_text("[Settings]\ngtk-decoration-layout=close:\ngtk-application-prefer-dark-theme=0\n")
    (gtk4 / "gtk.css").write_text("window { color: red; }\n")
    chosen = five.look()
    five.install("--no-sddm")
    check("environment.d is used without need", not (five.home / ".config/environment.d").exists())
    five.session(*ENTER)
    check("the user's own style sheet was lost", "color: red" in (gtk4 / "gtk.css").read_text())
    five.session(("lucent-session-restore",))
    check("chosen values are not back", five.look() == chosen)


def without_dolphin_glass():
    """Without Dolphin AB Glass, Dolphin is at once as it was. With KDE's own tools."""
    for own in (False, True):
        six = Home()
        config = six.home / ".config"
        six.env["XDG_DATA_DIRS"] = str(distribution_dolphin(six))
        if own:
            for name, text in {"Kvantum/kvantum.kvconfig": "[General]\ntheme=KvArc\n",
                               "dolphinrc": "[General]\nVersion=202\n\n[UiSettings]\nColorScheme=BreezeDark\n",
                               "qt6ct/qt6ct.conf": "[Appearance]\nstyle=Fusion\n"}.items():
                (config / name).parent.mkdir(parents=True, exist_ok=True)
                (config / name).write_text(text)
        former = six.look()
        six.install("--no-sddm", "--prefix", six.prefix, "--dolphin-glass")
        six.env.update({"LUCENT_DOLPHIN": "true", "XDG_CURRENT_DESKTOP": "niri"})
        six.run(six.prefix / "share/lucent/kvantum/lucent-dolphin")
        del six.env["LUCENT_DOLPHIN"], six.env["XDG_CURRENT_DESKTOP"]
        themed = (config / "dolphinrc").read_text()
        check(f"Dolphin was not themed: {themed}", "ColorScheme=LucentAB-" in themed and "Theme=Lucent3D" in themed
              and "LucentAB-" in (config / "Kvantum/kvantum.kvconfig").read_text())
        six.install("--update", "--no-sddm", "--no-dolphin-glass")
        now = [{k: v for k, v in part.items() if "environment.d" not in k} for part in six.look()]
        check(f"--no-dolphin-glass does not give Dolphin back (own settings: {own}): {now[0]}", now == list(former))
        traces = [n for n in [*tree(six.home), *folders(six.home)] if "LucentAB" in n and "/lucent/" not in n]
        check(f"--no-dolphin-glass leaves themes: {traces[:3]}", not traces)


def refuses_without_a_session():
    """Without a compositor and a shell that work, nothing is touched."""
    seven = Home()
    seven.niri.parent.mkdir(parents=True)
    seven.niri.write_text(FORMER)
    os_release = seven.root / "os-release"
    os_release.write_text("ID=fedora\n")
    seven.env["LUCENT_OS_RELEASE"] = str(os_release)
    script(seven.tools / "dnf", 'for name in "$@"; do case $name in kvantum | wlogout) echo "$name" ;; esac; done\n')
    before = tree(seven.home)
    for version in ("0.2.1", ""):
        seven.quickshell(version)
        said = seven.install("--no-sddm", "--prefix", seven.prefix, code=1)
        check(f"Quickshell '{version}' was accepted: {said}", "0.3.0 or later" in said and "errornointernet/quickshell" in said)
        check("a refused installation changed something", tree(seven.home) == before and not seven.prefix.exists())
    said = seven.install("--check", "--dolphin-glass", code=1)
    check(f"a package Fedora does not have is dropped in silence: {said}", "Not in the enabled repositories: qt6ct" in said)
    check(f"Kvantum has another name in Fedora: {said}", "sudo dnf install" in said and "kvantum-qt6" not in said
          and "kvantum" in said.partition("sudo dnf install ")[2].splitlines()[0].split())
    seven.install("--no-sddm", "--prefix", seven.prefix, "--force")
    seven.valid("after --force")
    seven.quickshell("0.3.2")
    said = seven.install("--check", code=None)  # other tools may be missing where this runs
    check(f"--check does not work with another prefix: {said}", f"installed in {seven.prefix}" in said)


SCENARIOS = (over_a_configuration, in_home_over_a_link, dolphin_on_request, look_of_stock_gnome,
             look_with_chosen_values, without_dolphin_glass, refuses_without_a_session)
with concurrent.futures.ThreadPoolExecutor(4) as pool:
    for scenario, result in [(s, pool.submit(s)) for s in SCENARIOS]:
        if result.exception():
            failures.append(f"{scenario.__name__}: {result.exception()}")
if failures:
    print("portable-install failed:\n  " + "\n  ".join(failures))
    sys.exit(1)
print("portable-install: ok")
