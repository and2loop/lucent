// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    property string outputName: ""
    idx: 6
    heading: I18n.t("settings.energy")
    Component.onCompleted: ShellState.applyLimit()

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("energy.profile")
            detailText: ShellState.batteryInfo >= 0 ? I18n.t("energy.battery", { n: ShellState.batteryInfo }) : ""
            available: ShellState.batteryPresent && ShellState.profilesAvailable
            keywords: ["settings.energy", "energy.profile", "energy.saving", "energy.balanced", "energy.performance"]
            synonyms: "battery batería"
            SettingsSelector {
                label: I18n.t("energy.profile")
                options: ShellState.hasPerformance
                    ? [I18n.t("energy.saving"), I18n.t("energy.balanced"), I18n.t("energy.performance")]
                    : [I18n.t("energy.saving"), I18n.t("energy.balanced")]
                vals: ShellState.hasPerformance ? ["power-saver", "balanced", "performance"] : ["power-saver", "balanced"]
                val: ShellState.profileName
                onPick: v => ShellState.setProfile(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.lid")
            keywords: ["settings.energy", "cc.lid", "settings.lid"]
            synonyms: "sleep suspend suspender suspensión reposo"
            Switch {
                label: I18n.t("settings.lid")
                isActive: ShellState.lidMode
                onChange: v => ShellState.lidMode = v
            }
        }
    }
    property var timers: ({ lock: 5, screen_off: 7, suspend_battery: 0 })
    FileView {
        path: Theme.dirName + "/idle.conf"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var found = { lock: 5, screen_off: 7, suspend_battery: 0 }
            var lines = text().split("\n")
            for (var i = 0; i < lines.length; i++) {
                var m = lines[i].match(/^\s*(\w+)\s*=\s*(\d+)\s*$/)
                if (m && found[m[1]] !== undefined)
                    found[m[1]] = Number(m[2])
            }
            view.timers = found
        }
    }
    function setTimer(name, minutes) {
        var next = Object.assign({}, timers)
        next[name] = minutes
        timers = next
        Backend.run(["idle", "set", name, String(minutes)])
    }
    function minuteLabels(list) {
        return list.map(m => m === 0 ? I18n.t("settings.never") : I18n.t("settings.minutes", { n: m }))
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.lock_after")
            keywords: ["settings.energy", "settings.lock_after"]
            synonyms: "idle timer inactividad reposo bloqueo suspender lock sleep suspend"
            below: true
            SettingsSelector {
                label: I18n.t("settings.lock_after")
                options: view.minuteLabels([0, 2, 5, 10, 15, 30])
                vals: [0, 2, 5, 10, 15, 30]
                val: view.timers.lock
                onPick: v => view.setTimer("lock", v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.screen_off_after")
            keywords: ["settings.energy", "settings.screen_off_after"]
            synonyms: "idle timer inactividad reposo bloqueo suspender lock sleep suspend"
            below: true
            SettingsSelector {
                label: I18n.t("settings.screen_off_after")
                options: view.minuteLabels([0, 5, 7, 10, 15, 30])
                vals: [0, 5, 7, 10, 15, 30]
                val: view.timers.screen_off
                onPick: v => view.setTimer("screen_off", v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.suspend_after")
            keywords: ["settings.energy", "settings.suspend_after"]
            synonyms: "idle timer inactividad reposo bloqueo suspender lock sleep suspend"
            below: true
            SettingsSelector {
                label: I18n.t("settings.suspend_after")
                options: view.minuteLabels([0, 15, 30, 60])
                vals: [0, 15, 30, 60]
                val: view.timers.suspend_battery
                onPick: v => view.setTimer("suspend_battery", v)
            }
        }
    }
}
