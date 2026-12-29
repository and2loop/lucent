// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    idx: 9
    heading: I18n.t("settings.about")

    readonly property var fields: ["lucent", "system", "niri", "kernel", "cpu", "gpu", "ram", "displays"]
    property var info: ({})
    property bool copied: false

    Process {
        id: query
        command: [Paths.lucentConfig, "about"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    view.info = JSON.parse(text)
                } catch (e) {
                }
            }
        }
    }
    onVisibleChanged: if (visible) query.running = true
    Component.onCompleted: query.running = true
    Timer {
        id: feedback
        interval: 1800
        onTriggered: view.copied = false
    }
    function summary() {
        return fields.map(f => I18n.t("about." + f) + ": " + (info[f] || "—")).join("\n")
    }
    function copy() {
        Quickshell.execDetached([Paths.wlCopy, "--", summary()])
        copied = true
        feedback.restart()
    }

    SettingsGroup {
        Item {
            readonly property bool display: ShellState.settingMatches(["settings.about"], "lucent version about system acerca versión sistema")
            visible: display
            width: parent ? parent.width : 0
            implicitHeight: emblem.height + 28

            Rectangle {
                id: emblem
                x: 14
                y: 14
                width: Theme.letter(52)
                height: width
                radius: width / 2
                border.width: 1
                border.color: Theme.glassEdge
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.mix(Theme.orbNormal, Theme.glowWhite, 0.62) }
                    GradientStop { position: 0.48; color: Theme.mix(Theme.orbNormal, Theme.glowWhite, 0.22) }
                    GradientStop { position: 0.52; color: Theme.orbNormal }
                    GradientStop { position: 1.0; color: Theme.mix(Theme.orbNormal, Theme.glowWhite, 0.4) }
                }
                Rectangle {
                    x: parent.width * 0.18
                    y: 3
                    width: parent.width * 0.64
                    height: parent.height * 0.36
                    radius: height / 2
                    color: Theme.domeTop
                }
            }
            Column {
                anchors.left: emblem.right
                anchors.leftMargin: 14
                anchors.verticalCenter: emblem.verticalCenter
                Label {
                    kindName: "hero"
                    text: "Lucent"
                }
                Label {
                    kindName: "meta"
                    text: view.info.lucent || ""
                }
            }
        }
    }
    SettingsGroup {
        Repeater {
            model: view.fields.slice(1)
            SettingsRow {
                id: field
                required property string modelData
                heading: I18n.t("about." + modelData)
                keywords: ["settings.about", "about." + modelData]
                synonyms: "hardware version equipo versión"
                Label {
                    width: Math.min(implicitWidth, field.width * 0.62)
                    horizontalAlignment: Text.AlignRight
                    wrapMode: Text.WordWrap
                    text: view.info[field.modelData] || "—"
                    font.weight: Font.Normal
                }
            }
        }
        SettingsRow {
            heading: view.copied ? I18n.t("about.copied") : ""
            keywords: ["settings.about", "about.copy"]
            synonyms: "copy clipboard diagnostics copiar portapapeles diagnóstico"
            ButtonPill {
                label: I18n.t("about.copy")
                onPressed: view.copy()
            }
        }
    }
}
