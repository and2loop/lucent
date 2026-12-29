// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import Quickshell

// Where things are. Everything is found at run time: tools through PATH, Lucent's
// own commands and data next to this shell, and the facts of this machine and
// user in the environment that bin/lucent-shell prepares.
Singleton {
    id: root

    // share/lucent, the parent of this directory.
    readonly property string share: Quickshell.shellDir.replace(/\/[^/]*\/?$/, "")
    readonly property string binDir: fact("LUCENT_BIN_DIR")

    function fact(name, fallback) {
        var value = Quickshell.env(name)
        return value ? String(value) : (fallback || "")
    }
    // Absolute, because Niri starts some of these with its own PATH.
    function own(name) {
        return binDir === "" ? name : binDir + "/" + name
    }

    // Lucent's commands
    readonly property string backupCorrupt: own("lucent-backup-corrupt")
    readonly property string capture: own("lucent-capture")
    readonly property string caps: own("lucent-caps")
    readonly property string launch: own("lucent-launch")
    readonly property string lock: own("lucent-lock")
    readonly property string lucentAnnotateCapture: own("lucent-annotate-capture")
    readonly property string lucentClipboard: own("lucent-clipboard")
    readonly property string lucentColor: own("lucent-color")
    readonly property string lucentConfig: own("lucent-config")
    readonly property string lucentDisplays: own("lucent-displays")
    readonly property string lucentGray: own("lucent-gray")
    readonly property string lucentMode: own("lucent-mode")
    readonly property string lucentPanel: own("lucent-panel")
    readonly property string lucentRecord: own("lucent-record")
    readonly property string minimize: own("lucent-minimize")
    readonly property string search: own("lucent-search")

    // System tools
    readonly property string blueman: "blueman-manager"
    readonly property string brightnessctl: "brightnessctl"
    readonly property string busctl: "busctl"
    readonly property string curl: "curl"
    readonly property string dbusMonitor: "dbus-monitor"
    readonly property string env: "env"
    readonly property string gtkLaunch: "gtk-launch"
    readonly property string mkdir: "mkdir"
    readonly property string niri: "niri"
    readonly property string nmEditor: "nm-connection-editor"
    readonly property string notifySend: "notify-send"
    readonly property string powerprofilesctl: "powerprofilesctl"
    readonly property string pwPlay: "pw-play"
    readonly property string rm: "rm"
    readonly property string setpriv: "setpriv"
    readonly property string sh: "sh"
    readonly property string sleep: "sleep"
    readonly property string systemctl: "systemctl"
    readonly property string systemdInhibit: "systemd-inhibit"
    readonly property string systemdRun: "systemd-run"
    readonly property string wlCopy: "wl-copy"
    readonly property string wpctl: "wpctl"
    readonly property string xdgOpen: "xdg-open"

    // Default applications, until Settings chooses others
    readonly property string terminal: fact("LUCENT_BIN_TERMINAL", "xdg-terminal-exec")
    readonly property string terminalId: fact("LUCENT_DEFAULT_TERMINAL")
    readonly property string terminalName: fact("LUCENT_NAME_TERMINAL", "Terminal")
    readonly property string files: fact("LUCENT_BIN_FILES", "xdg-open")
    readonly property string filesId: fact("LUCENT_DEFAULT_FILES")
    readonly property string filesName: fact("LUCENT_NAME_FILES", "Files")
    readonly property string editor: fact("LUCENT_BIN_EDITOR", "xdg-open")
    readonly property string editorId: fact("LUCENT_DEFAULT_EDITOR")
    readonly property string editorName: fact("LUCENT_NAME_EDITOR", "Text Editor")
    readonly property string browser: fact("LUCENT_BIN_BROWSER", "xdg-open")
    readonly property string browserId: fact("LUCENT_DEFAULT_BROWSER")
    readonly property string browserName: fact("LUCENT_NAME_BROWSER", "Web Browser")
    // Files, so they are right even before the icon theme is set.
    readonly property string iconDir: share.replace(/\/[^/]*$/, "") + "/icons/Lucent3D/256x256/apps/"
    readonly property string iconTerminal: iconDir + "utilities-terminal.png"
    readonly property string iconFiles: iconDir + "system-file-manager.png"
    readonly property string iconEditor: iconDir + "accessories-text-editor.png"
    readonly property string iconSettings: iconDir + "lucent-settings.png"
    readonly property string iconBrowser: fact("LUCENT_ICON_BROWSER", browserId || "web-browser")

    // Data
    readonly property string emojis: share + "/emojis.json"
    readonly property string sounds: share + "/sounds"
    readonly property string bundledDay: share + "/wallpapers/day.jpg"
    readonly property string bundledNight: share + "/wallpapers/night.jpg"
    readonly property string valenciaDay: share + "/wallpapers/valencia-day.jpg"
    readonly property string valenciaNight: share + "/wallpapers/valencia-night.jpg"
    readonly property string dayWallpaper: fact("LUCENT_WALLPAPER_DAY", bundledDay)
    readonly property string nightWallpaper: fact("LUCENT_WALLPAPER_NIGHT", valenciaNight)
    readonly property string fontName: "Source Sans 3"
    readonly property string fontMono: "JetBrains Mono"

    // This user and machine
    readonly property string user: fact("LUCENT_USER_NAME", Quickshell.env("USER") || "")
    readonly property string fullName: fact("LUCENT_FULL_NAME", user)
    readonly property string avatar: fact("LUCENT_AVATAR")
    readonly property string machine: fact("LUCENT_MACHINE", "localhost")
    readonly property string system: fact("LUCENT_SYSTEM", "Linux")
    readonly property string pamService: fact("LUCENT_PAM_SERVICE", "login")
    readonly property string pamDir: Quickshell.env("LUCENT_PAM_DIR") || "/etc/pam.d"
}
