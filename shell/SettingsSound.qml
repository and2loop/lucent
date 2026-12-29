// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Services.Pipewire

SettingsSection {
    id: view

    idx: 5
    heading: I18n.t("cc.sound")

    function nodes(sink) {
        return Pipewire.nodes.values.filter(n => n.isSink === sink && !n.isStream && n.audio).slice(0, 4)
    }
    readonly property var outputList: nodes(true)
    readonly property var entryList: nodes(false)
    PwObjectTracker {
        objects: view.outputList.concat(view.entryList)
    }
    function label(n) {
        return n ? (n.nickname || n.description || n.name) : ""
    }

    component Devices: SettingsRow {
        id: items
        property var nodes: []
        property var selected: null
        property string isEmpty: ""
        below: true
        Column {
            width: parent.width
            Label {
                visible: items.nodes.length === 0
                kindName: "meta"
                height: 24
                text: items.isEmpty
            }
            Repeater {
                model: items.nodes
                ListRow {
                    required property var modelData
                    label: view.label(modelData)
                    isOn: items.selected === modelData
                    selected: items.selected === modelData
                    clickable: items.selected !== modelData
                    onPressed: ShellState.launch([Paths.wpctl, "set-default", String(modelData.id)])
                }
            }
        }
    }

    SettingsGroup {
        Devices {
            heading: I18n.t("audio.output")
            keywords: ["cc.sound", "audio.output"]
            synonyms: "volume speaker volumen altavoz sonido"
            nodes: view.outputList
            selected: ShellState.outputName
            isEmpty: I18n.t("audio.no_output")
        }
        Devices {
            heading: I18n.t("audio.mic")
            keywords: ["cc.sound", "audio.mic", "settings.input"]
            synonyms: "volume microphone volumen micrófono"
            nodes: view.entryList
            selected: ShellState.entry
            isEmpty: I18n.t("audio.no_mic")
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.sounds")
            keywords: ["cc.sound", "settings.sounds"]
            Switch {
                label: I18n.t("settings.sounds")
                isActive: !Theme.noSounds
                onChange: v => Theme.setSounds(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.sounds_pointer")
            detailText: Theme.noSounds ? I18n.t("settings.sounds_dimmed") : ""
            keywords: ["cc.sound", "settings.sounds_pointer"]
            Switch {
                label: I18n.t("settings.sounds_pointer")
                enabled: !Theme.noSounds
                isActive: !Theme.noHover
                onChange: v => Theme.setDockHover(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.music_lockscreen")
            keywords: ["cc.sound", "settings.music_lockscreen"]
            Switch {
                label: I18n.t("settings.music_lockscreen")
                isActive: !OptionLockscreen.conceal
                onChange: v => OptionLockscreen.write(!v)
            }
        }
    }
}
