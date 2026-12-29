// SPDX-License-Identifier: GPL-3.0-or-later
// Starts applications through Niri, so they do not depend on the shell.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: launcher

    readonly property string socketNiri: Quickshell.env("NIRI_SOCKET") || ""
    readonly property var codeField: /^%[fFuUdDnNickvm]$/

    signal launched(string label, var order, string id)

    function open(order, directory, label, id) {
        if (!order || order.length === 0)
            return
        launcher.launched(String(label || ""), order, String(id || ""))
        var cmd = []
        for (var i = 0; i < order.length; i++)
            cmd.push(String(order[i]))
        if (Paths.launch !== "")
            cmd = [Paths.launch, String(label || "")].concat(cmd)
        if (directory)
            cmd = [Paths.env, "-C", String(directory), "--"].concat(cmd)
        if (socketNiri !== "" && Paths.niri !== "")
            spawnInNiri(cmd)
        else
            spawnInScope(cmd)
    }

    function openEntry(entry) {
        if (!entry)
            return
        var cmd = []
        var c = entry.command || []
        for (var i = 0; i < c.length; i++)
            if (!codeField.test(c[i]))
                cmd.push(c[i])
        if (cmd.length === 0)
            return
        if (entry.runInTerminal)
            cmd = DefaultApps.terminal.order.concat("-e", cmd)
        open(cmd, entry.workingDirectory, entry.name || "", entry.id || "")
    }

    function openAction(entry, actionName) {
        if (!actionName)
            return
        openEntry({
            id: entry ? entry.id : "",
            name: actionName.name || (entry ? entry.name : ""),
            command: actionName.command || [],
            workingDirectory: entry ? entry.workingDirectory : "",
            runInTerminal: entry ? entry.runInTerminal : false
        })
    }

    function spawnInNiri(cmd) {
        var p = niriRunner.createObject(launcher, {
            command: [Paths.niri, "msg", "action", "spawn", "--"].concat(cmd),
            order: cmd
        })
        p.running = true
    }

    // Only when Niri does not answer. What the shell sets for itself stays here.
    function spawnInScope(cmd) {
        cmd = [Paths.env, "-u", "MALLOC_CONF", "--"].concat(cmd)
        if (Paths.systemdRun !== "")
            Quickshell.execDetached([Paths.systemdRun, "--user", "--scope", "--collect", "--quiet", "--"].concat(cmd))
        else
            Quickshell.execDetached(cmd)
    }

    Component {
        id: niriRunner
        Process {
            property var order: []
            onExited: (code, status) => {
                if (code !== 0) {
                    console.warn("Launcher: niri did not reply (" + code + "), using systemd-run --scope")
                    launcher.spawnInScope(order)
                }
                destroy()
            }
        }
    }
}
