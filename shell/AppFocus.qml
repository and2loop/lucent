// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string appId: NiriState.focusedApp
    readonly property bool hasWindow: NiriState.hasFocusedWindow

    function lookup(o) {
        return Object.assign(Object.create(null), o)
    }

    readonly property var names: lookup({
        "alacritty": "Alacritty", "org.alacritty.alacritty": "Alacritty",
        "code": "VS Code", "code-oss": "VS Code", "vscodium": "VSCodium", "codium": "VSCodium",
        "firefox": "Firefox", "foot": "Foot", "kitty": "Kitty",
        "jetbrains-studio": "Android Studio", "android-studio": "Android Studio",
        "org.pulseaudio.pavucontrol": I18n.t("app.volume"), "pavucontrol": I18n.t("app.volume"),
        "nm-connection-editor": I18n.t("app.connections"), ".blueman-manager-wrapped": "Bluetooth",
        "blueman-manager": "Bluetooth", "org.gnome.nautilus": I18n.t("clip.files"), "mpv": "mpv",
        "obsidian": "Obsidian", "onlyoffice": "OnlyOffice", "onlyoffice-desktopeditors": "OnlyOffice",
        "desktopeditors": "OnlyOffice", "discord": "Discord", "telegramdesktop": "Telegram",
        "com.obsproject.studio": "OBS Studio", "virtualbox": "VirtualBox"
    })
    readonly property var iconSet: {
        var d = lookup({})
        var chosen = DefaultApps.all
        for (var k = 0; k < chosen.length; k++)
            d[chosen[k].label] = chosen[k].iconName
        return d
    }

    readonly property var entry: {
        var n = DesktopEntries.applications.values.length
        return n >= 0 && hasWindow && appId !== "" ? DesktopEntries.heuristicLookup(appId) : null
    }

    function readable(id) {
        var t = String(id).split(".").pop().replace(/[-_]+/g, " ").trim()
        return t === "" ? String(id) : t.charAt(0).toUpperCase() + t.slice(1)
    }

    readonly property bool isSettings: hasWindow && appId === "org.quickshell" && NiriState.titleFocused === I18n.t("cc.settings")
    readonly property string label: {
        if (!hasWindow)
            return I18n.t("app.desktop")
        if (isSettings)
            return I18n.t("cc.settings")
        if (appId === "")
            return I18n.t("app.application")
        var m = names[appId] !== undefined ? names[appId] : names[appId.toLowerCase()]
        if (m !== undefined)
            return m
        if (entry && entry.name)
            return AppNames.of(entry)
        return readable(appId)
    }
    readonly property string iconPath: {
        if (!hasWindow)
            return ""
        if (isSettings)
            return "file://" + Paths.iconSettings
        if (iconSet[label] !== undefined)
            return DefaultApps.iconUrl(iconSet[label])
        if (entry && entry.icon) {
            var i = String(entry.icon)
            if (i.indexOf("/") === 0)
                return "file://" + i
            return Quickshell.iconPath(i, true)
        }
        return ""
    }

    readonly property string title: hasWindow ? NiriState.titleFocused : ""

    readonly property var translations: lookup({
        "new window": "Nueva ventana", "new private window": "Nueva ventana privada",
        "new incognito window": "Nueva ventana de incógnito", "new empty window": "Nueva ventana vacía",
        "new tab": "Nueva pestaña", "profile manager": "Gestor de perfiles", "open new window": "Nueva ventana",
        "open a new window": "Nueva ventana", "open a new tab": "Nueva pestaña",
        "abrir una nueva ventana": "Nueva ventana", "abrir una nueva pestaña": "Nueva pestaña"
    })
    function translate(label) {
        var n = String(label || "").trim()
        var t = I18n.language === "es" ? translations[n.toLowerCase()] : undefined
        return t !== undefined ? t : n
    }

    readonly property var actionList: {
        var outside = []
        var a = entry && entry.actions ? entry.actions : []
        for (var i = 0; i < a.length && outside.length < 4; i++) {
            if (a[i] && a[i].name && a[i].command && a[i].command.length > 0)
                outside.push({ label: translate(a[i].name), actionName: a[i] })
        }
        return outside
    }
}
