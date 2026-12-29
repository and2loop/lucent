// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The applications chosen in Settings, falling back to the configured ones.
Singleton {
    id: root

    property var saved: ({})
    FileView {
        id: defaultsFile
        path: Theme.dirName + "/defaults.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.saved = JSON.parse(text()) || ({})
            } catch (e) {
                root.saved = ({})
            }
        }
        onLoadFailed: root.saved = ({})
    }
    Connections {
        target: Backend
        function onDone(group, ok) {
            if (group === "apps")
                defaultsFile.reload()
        }
    }

    // Only the identifier is saved; the rest comes from its desktop file as it is now.
    function pick(role, id, name, icon, command) {
        var s = saved[role]
        var list = DesktopEntries.applications.values
        var e = s && s.id && s.id !== id ? list.find(d => d.id === s.id) : null
        if (!e)
            return { id: id, label: (AppNames.language !== "en" && AppNames.names[id]) || name, iconName: icon, order: [command], appIds: [id.toLowerCase()] }
        var words = Array.from(e.command).filter(w => !Launcher.codeField.test(w))
        var order = e.runInTerminal ? root.terminal.order.concat("-e", words) : words
        var ids = [String(e.id).toLowerCase()]
        if (e.startupClass)
            ids.push(String(e.startupClass).toLowerCase())
        return { id: e.id, label: AppNames.names[e.id] || e.name || e.id, iconName: e.icon || "application-x-executable", order: order, appIds: ids }
    }
    readonly property var terminal: pick("terminal", Paths.terminalId, Paths.terminalName, Paths.iconTerminal, Paths.terminal)
    readonly property var files: pick("files", Paths.filesId, Paths.filesName, Paths.iconFiles, Paths.files)
    readonly property var editor: pick("editor", Paths.editorId, Paths.editorName, Paths.iconEditor, Paths.editor)
    readonly property var browser: pick("browser", Paths.browserId, Paths.browserName, Paths.iconBrowser, Paths.browser)
    readonly property var all: [terminal, files, editor, browser]

    // Only the configured file manager is known to understand --select.
    function reveal(path) {
        return files.id === Paths.filesId ? files.order.concat("--select", path)
                                          : files.order.concat(path.substring(0, path.lastIndexOf("/")) || "/")
    }
    function iconUrl(name) {
        var n = String(name || "")
        return n.indexOf("/") === 0 ? "file://" + n : Quickshell.iconPath(n, "application-x-executable")
    }
}
