// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick

Popup {
    id: win

    keyName: "recording"
    spaceNames: "quickshell-recording"
    blurRadius: Theme.panelRadius
    blurTarget: glass

    readonly property int boxWidth: 272
    readonly property int padding: 16

    function begin() {
        Sounds.playSound("dock_click")
        ShellState.closeRecording(true)
        ShellState.beginRecording()
    }
    function annotate() {
        Sounds.playSound("dock_click")
        ShellState.closeRecording(true)
        ShellState.annotateCapture()
    }
    onAboutToOpen: beginButton.forceActiveFocus()

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: win.boxWidth
        height: bodyText.implicitHeight + 2 * win.padding
        x: Math.round((win.width - width) / 2)
        y: 44 - (1 - win.appearance) * Theme.shiftPopup
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.Top
        scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.appearance))
        Accessible.role: Accessible.Pane
        Accessible.name: I18n.t("record.title")

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: bodyText
            x: win.padding
            y: win.padding
            width: parent.width - 2 * win.padding
            spacing: 8

            Row {
                spacing: 8
                height: 22
                IcoRecord {
                    anchors.verticalCenter: parent.verticalCenter
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Theme.letter(15)
                    font.weight: Font.Bold
                    text: I18n.t("record.title")
                }
            }

            Selector {
                options: [I18n.t("cap.screen"), I18n.t("cap.zone")]
                current: ShellState.prefMode
                label: I18n.t("record.what")
                onChoose: i => ShellState.prefMode = i
            }

            Repeater {
                model: [
                    { label: I18n.t("record.audio_system"), keyName: "system" },
                    { label: I18n.t("audio.mic"), keyName: "mic" }
                ]
                Item {
                    id: audioRow
                    required property var modelData
                    readonly property bool isActive: modelData.keyName === "system" ? ShellState.preferSystemAudio : ShellState.preferMicrophoneAudio
                    width: bodyText.width
                    height: 30
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: audioRow.modelData.label
                    }
                    MouseArea {
                        anchors.left: parent.left
                        anchors.right: recordingSwitch.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        cursorShape: Qt.PointingHandCursor
                        onClicked: recordingSwitch.toggle()
                    }
                    Switch {
                        id: recordingSwitch
                        anchors.right: parent.right
                        anchors.rightMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        isActive: audioRow.isActive
                        label: audioRow.modelData.label
                        onChange: v => {
                            if (audioRow.modelData.keyName === "system")
                                ShellState.preferSystemAudio = v
                            else
                                ShellState.preferMicrophoneAudio = v
                        }
                    }
                }
            }

            Item {
                id: beginButton
                width: parent.width
                height: 40
                activeFocusOnTab: true
                focus: true
                Keys.onReturnPressed: win.begin()
                Keys.onEnterPressed: win.begin()
                Keys.onSpacePressed: win.begin()
                Accessible.role: Accessible.Button
                Accessible.name: I18n.t("record.begin")
                Accessible.description: I18n.t("record.begin_desc")
                Accessible.focusable: true
                Accessible.onPressAction: win.begin()
                scale: beginArea.pressed && !Theme.reduceMotion ? 0.97 : 1
                Behavior on scale {
                    enabled: !Theme.reduceMotion
                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                }
                Relief {
                    anchors.fill: parent
                    radius: height / 2
                    isOn: true
                    isHovered: beginArea.containsMouse || beginButton.activeFocus
                    sunken: beginArea.pressed
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10
                        height: 10
                        radius: 5
                        color: Theme.coral
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        font.pixelSize: Theme.letter(14)
                        font.weight: Font.Bold
                        color: Theme.textOnAccent
                        text: I18n.t("record.begin")
                    }
                }
                MouseArea {
                    id: beginArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: Sounds.playSound("hover")
                    onClicked: win.begin()
                }
                FocusRing {
                    display: beginButton.activeFocus
                    cornerRadius: height / 2
                }
            }

            Rectangle {
                id: annotateItem
                width: parent.width
                height: 30
                radius: Theme.capsule(height)
                color: annotateArea.pressed ? Theme.pressed : (annotateArea.containsMouse || activeFocus ? Theme.hoverSoft : "transparent")
                activeFocusOnTab: true
                Keys.onReturnPressed: win.annotate()
                Keys.onEnterPressed: win.annotate()
                Keys.onSpacePressed: win.annotate()
                Accessible.role: Accessible.Button
                Accessible.name: I18n.t("record.annotate")
                Accessible.description: I18n.t("record.annotate_desc")
                Accessible.focusable: true
                Accessible.onPressAction: win.annotate()
                Label {
                    anchors.centerIn: parent
                    font.pixelSize: Theme.letter(13)
                    color: Theme.link
                    text: I18n.t("record.annotate")
                }
                MouseArea {
                    id: annotateArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: Sounds.playSound("hover")
                    onClicked: win.annotate()
                }
                FocusRing {
                    display: annotateItem.activeFocus
                    cornerRadius: annotateItem.radius
                    slack: 0
                }
            }
        }
    }
}
