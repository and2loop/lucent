// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    property string outputName: ""
    idx: 8
    heading: I18n.t("settings.apps")

    property var roles: ({})
    Process {
        id: query
        command: [Paths.lucentConfig, "apps", "list", I18n.language]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    view.roles = JSON.parse(text)
                } catch (e) {
                }
            }
        }
    }
    onVisibleChanged: if (visible) query.running = true
    Component.onCompleted: query.running = true
    Connections {
        target: Backend
        function onDone(group, ok) {
            if (group === "apps")
                query.running = true
        }
    }

    SettingsGroup {
        SettingsRow {
            available: Backend.lastErrorGroup === "apps" && Backend.lastError !== ""
            detailText: Backend.lastError === "mimeapps-readonly" ? I18n.t("apps.readonly") : Backend.lastError
            keywords: ["settings.apps", "settings.default_apps"]
        }
        Repeater {
            model: ["browser", "files", "terminal", "editor", "images", "video"]
            SettingsRow {
                id: role
                required property string modelData
                readonly property var info: view.roles[modelData] || null
                heading: I18n.t("apps." + modelData)
                keywords: ["settings.apps", "settings.default_apps", "apps." + modelData]
                synonyms: "default applications predeterminadas aplicaciones"
                SettingsChoice {
                    label: role.heading
                    options: role.info ? role.info.options.map(o => ({ value: o.id, text: o.name })) : []
                    val: role.info && role.info.options.some(o => o.id === role.info.current) ? role.info.current : ""
                    emptyText: I18n.t("apps.none")
                    onPick: v => Backend.run(["apps", "set", role.modelData, v])
                }
            }
        }
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.language")
            keywords: ["settings.apps", "settings.language"]
            synonyms: "english spanish inglés español"
            SettingsSelector {
                label: I18n.t("settings.language")
                options: ["English", "Español"]
                vals: ["en", "es"]
                val: I18n.language
                onPick: v => I18n.setLanguage(v)
            }
        }
        SettingsRow {
            heading: I18n.t("apps.clock")
            keywords: ["settings.apps", "apps.clock", "apps.clock_24", "apps.clock_12"]
            synonyms: "time format hora formato"
            SettingsSelector {
                label: I18n.t("apps.clock")
                options: [I18n.t("apps.clock_24"), I18n.t("apps.clock_12")]
                vals: ["24", "12"]
                val: Theme.clockHours
                onPick: v => Theme.setClock(v)
            }
        }
        SettingsRow {
            heading: I18n.t("apps.week_start")
            keywords: ["settings.apps", "apps.week_start"]
            synonyms: "calendar monday sunday calendario lunes domingo"
            SettingsSelector {
                label: I18n.t("apps.week_start")
                options: [I18n.t("day.1"), I18n.t("day.0")]
                vals: ["monday", "sunday"]
                val: Theme.weekStart
                onPick: v => Theme.setWeekStart(v)
            }
        }
        SettingsRow {
            heading: I18n.t("apps.units")
            keywords: ["settings.apps", "apps.units", "apps.units_metric", "apps.units_imperial"]
            synonyms: "temperature celsius fahrenheit temperatura weather tiempo"
            SettingsSelector {
                label: I18n.t("apps.units")
                options: [I18n.t("apps.units_metric"), I18n.t("apps.units_imperial")]
                vals: ["metric", "imperial"]
                val: Theme.units
                onPick: v => Theme.setUnits(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.cheatsheet")
            detailText: Shortcuts.comboOf("lucent-shortcuts")
            keywords: ["settings.apps", "settings.cheatsheet"]
            synonyms: "keys keybindings atajos teclas"
            ButtonPill {
                label: I18n.t("action.open")
                onPressed: ShellState.openShortcuts(view.outputName)
            }
        }
    }
}
