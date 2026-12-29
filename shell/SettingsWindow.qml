// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

FloatingWindow {
    id: win

    title: I18n.t("cc.settings")
    implicitWidth: Math.round(860 * Math.max(1, Theme.textScale))
    implicitHeight: 620
    minimumSize: Qt.size(700, 420)
    color: "transparent"
    onClosed: ShellState.closeSettings()
    Component.onCompleted: Backend.clearError()
    BackgroundEffect.blurRegion: Region {
        item: Theme.blurZone(glass)
        radius: Theme.menuRadius
    }

    readonly property string outputName: screen ? screen.name : ShellState.activeScreen()
    readonly property var sections: [
        { heading: "settings.looks", glyph: "sun", view: looks },
        { heading: "settings.displays", glyph: "screen", view: displays },
        { heading: "settings.network", glyph: "wifi", view: network },
        { heading: "settings.input", glyph: "keyboard", view: input },
        { heading: "settings.desktop", glyph: "pin", view: desktop },
        { heading: "cc.sound", glyph: "speaker", view: sound },
        { heading: "settings.energy", glyph: "battery", view: energy },
        { heading: "settings.clipboard", glyph: "clipboard", view: clipboard },
        { heading: "settings.apps", glyph: "apps", view: apps },
        { heading: "settings.about", glyph: "info", view: about }
    ]

    Connections {
        target: ShellState
        function onSettingsRequestsChanged() {
            NiriState.restoreWindow(NiriState.ownWindowId(win.title))
        }
        function onSettingsQueryChanged() {
            if (field.text !== ShellState.settingsQuery)
                field.text = ShellState.settingsQuery
        }
    }

    Glass {
        id: glass
        anchors.fill: parent
        cornerRadius: Theme.menuRadius
        hasShadow: false
        revive: false
        alpha: Theme.menuOpacity

        FocusScope {
            id: root
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: {
                if (ShellState.settingsQuery !== "")
                    field.text = ""
                else
                    ShellState.closeSettings()
            }

            Item {
                id: header
                width: parent.width
                height: 46
                MouseArea {
                    anchors.fill: parent
                    onPressed: {
                        if (win.startSystemMove)
                            win.startSystemMove()
                    }
                }
                Image {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    sourceSize: Qt.size(44, 44)
                    source: "file://" + Paths.iconSettings
                }
                Label {
                    x: 44
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("cc.settings")
                    font.weight: Font.Bold
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    ButtonRound {
                        label: I18n.t("bar.minimize")
                        onPressed: NiriState.minimizeCurrentWindow()
                        Rectangle { width: 10; height: 2; radius: 1; color: Theme.text }
                    }
                    ButtonRound {
                        label: I18n.t("action.close")
                        onPressed: ShellState.closeSettings()
                        Label { text: "×"; font.pixelSize: Theme.letter(17) }
                    }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Theme.divider
                }
            }

            Item {
                id: side
                y: header.height
                width: Theme.letter(224)
                height: parent.height - y

                Rectangle {
                    id: box
                    x: 10
                    y: 10
                    width: parent.width - 20
                    height: 32
                    radius: 16
                    color: Theme.tooltip
                    border.width: 1
                    border.color: field.activeFocus ? Theme.indicator : Theme.glassEdge
                    TextInput {
                        id: field
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        focus: true
                        clip: true
                        color: Theme.text
                        selectionColor: Theme.aeroBlue
                        selectedTextColor: Theme.textOnAccent
                        selectByMouse: true
                        font.family: Paths.fontName
                        font.pixelSize: Theme.letter(14)
                        font.weight: Font.DemiBold
                        activeFocusOnTab: true
                        Accessible.name: I18n.t("settings.search")
                        onTextChanged: {
                            ShellState.settingsQuery = text
                            sheet.contentY = 0
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: field.text === ""
                            color: Theme.dimmed
                            font.weight: Font.Normal
                            text: I18n.t("settings.search")
                        }
                    }
                }
                Column {
                    x: 10
                    y: 52
                    width: parent.width - 20
                    spacing: 3
                    Repeater {
                        model: win.sections
                        Item {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property bool chosen: ShellState.settingsQuery === "" && ShellState.settingsSection === index
                            function ir() {
                                field.text = ""
                                ShellState.settingsSection = index
                                sheet.contentY = 0
                            }
                            visible: modelData.view.display
                            width: parent.width
                            height: 32
                            activeFocusOnTab: true
                            Keys.onReturnPressed: ir()
                            Keys.onSpacePressed: ir()
                            Accessible.role: Accessible.PageTab
                            Accessible.name: I18n.t(modelData.heading)
                            Accessible.selected: chosen
                            Accessible.onPressAction: ir()
                            Relief {
                                anchors.fill: parent
                                radius: 12
                                isOn: entry.chosen
                                isHovered: true
                                visible: entry.chosen || zone.containsMouse
                            }
                            IcoGlyph {
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 15
                                height: 15
                                kindName: entry.modelData.glyph
                                color: entry.chosen ? Theme.textOnAccent : Theme.text
                            }
                            Label {
                                x: 34
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - x - 6
                                text: I18n.t(entry.modelData.heading)
                                color: entry.chosen ? Theme.textOnAccent : Theme.text
                                font.weight: entry.chosen ? Font.Bold : Font.DemiBold
                            }
                            MouseArea {
                                id: zone
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: entry.ir()
                            }
                            FocusRing {
                                display: entry.activeFocus
                                cornerRadius: 12
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.divider
                }
            }

            Flickable {
                id: sheet
                x: side.width
                y: header.height
                width: parent.width - x
                height: parent.height - y - 8
                contentHeight: stack.implicitHeight + 28
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: stack
                    x: 16
                    y: 14
                    width: sheet.width - 32
                    spacing: 18

                    Label {
                        width: parent.width
                        visible: ShellState.settingsQuery.trim() !== "" && win.sections.every(s => !s.view.display)
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.dimmed
                        text: I18n.t("settings.no_match")
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                    SettingsLooks { id: looks }
                    SettingsDisplays {
                        id: displays
                        outputName: win.outputName
                    }
                    SettingsNetwork {
                        id: network
                        outputName: win.outputName
                    }
                    SettingsInput { id: input }
                    SettingsDesktop { id: desktop; outputName: win.outputName }
                    SettingsSound { id: sound }
                    SettingsEnergy { id: energy; outputName: win.outputName }
                    SettingsClipboard { id: clipboard; outputName: win.outputName }
                    SettingsApps {
                        id: apps
                        outputName: win.outputName
                    }
                    SettingsAbout { id: about }
                }
            }
        }
    }
}
