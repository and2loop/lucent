// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Services.Pipewire

Column {
    id: view

    width: parent ? parent.width : 0
    spacing: 2

    function nodes(sink) {
        return Pipewire.nodes.values.filter(n => n.isSink === sink && !n.isStream && n.audio).slice(0, 4)
    }
    readonly property var outputList: nodes(true)
    readonly property var entryList: nodes(false)
    readonly property bool hasMicrophone: ShellState.entry !== null
    PwObjectTracker {
        objects: view.outputList.concat(view.entryList)
    }
    function label(n) {
        return n ? (n.nickname || n.description || n.name) : ""
    }

    HeaderSubview {
        heading: I18n.t("cc.sound")
    }
    Label {
        x: 2
        height: 20
        kindName: "eyebrow"
        text: I18n.t("audio.output")
    }
    Label {
        visible: view.outputList.length === 0
        x: 9
        height: 24
        kindName: "meta"
        text: I18n.t("audio.no_output")
    }
    Repeater {
        model: view.outputList
        ListRow {
            required property var modelData
            label: view.label(modelData)
            isOn: ShellState.outputName === modelData
            selected: ShellState.outputName === modelData
            clickable: ShellState.outputName !== modelData
            onPressed: ShellState.launch([Paths.wpctl, "set-default", String(modelData.id)])
        }
    }

    Divider { above: 6; below: 4 }
    Item {
        width: parent.width
        height: 34
        Column {
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - muted.width - 10
            Label {
                width: parent.width
                kindName: "eyebrow"
                text: I18n.t("audio.mic")
            }
            Label {
                width: parent.width
                kindName: "meta"
                visible: text !== ""
                text: {
                    if (!view.hasMicrophone)
                        return I18n.t("audio.no_mic")
                    if (ShellState.microphoneInUse)
                        return I18n.t("audio.in_use", { apps: ShellState.microphoneUsers.join(", ") })
                    return ShellState.microphoneMuted ? I18n.t("audio.muted") : ""
                }
            }
        }
        ButtonRound {
            id: muted
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            enabled: view.hasMicrophone
            opacity: view.hasMicrophone ? 1 : 0.45
            label: I18n.t(ShellState.microphoneMuted ? "cc.unmute" : "cc.mute")
            onPressed: ShellState.toggleMicrophoneMute()
            IcoMicro {
                muted: ShellState.microphoneMuted
                color: Theme.text
            }
        }
    }
    Slider {
        compact: true
        label: I18n.t("audio.level")
        enabled: view.hasMicrophone
        activeFocusOnTab: view.hasMicrophone
        opacity: view.hasMicrophone ? (ShellState.microphoneMuted ? 0.65 : 1) : 0.45
        val: Math.max(0, ShellState.microphoneVolume)
        onMove: v => ShellState.setMicrophoneVolume(v / 100)
        onRelease: v => ShellState.setMicrophoneVolume(v / 100)
    }
    Repeater {
        model: view.entryList
        ListRow {
            required property var modelData
            label: view.label(modelData)
            isOn: ShellState.entry === modelData
            selected: ShellState.entry === modelData
            clickable: ShellState.entry !== modelData
            onPressed: ShellState.launch([Paths.wpctl, "set-default", String(modelData.id)])
        }
    }
    CardMpris {}
}
