// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick

Popup {
    id: win

    keyName: "privacy"
    spaceNames: "quickshell-privacy"
    blurRadius: Theme.menuRadius
    blurTarget: glass
    originButton: ShellState.barButton("privacy", ShellState.privacyScreen)

    readonly property int boxWidth: 320
    readonly property int padding: 14
    readonly property int edgeGap: 8

    readonly property int firstAction: Privacy.usages.findIndex(function (u) { return u.actionName !== "" })

    readonly property bool isEmpty: !Privacy.inUse

    function closeIfEmpty() {
        if (isEmpty)
            ShellState.closePrivacy(true)
    }
    onIsEmptyChanged: Qt.callLater(closeIfEmpty)
    Component.onCompleted: Qt.callLater(closeIfEmpty)

    Glass {
        alpha: Theme.menuOpacity
        id: glass
        elevation: 3
        cornerRadius: Theme.menuRadius
        width: win.boxWidth
        height: bodyText.implicitHeight + 2 * win.padding

        x: Math.max(win.edgeGap, Math.min(win.width - width - win.edgeGap, ShellState.privacyX - width / 2))
        y: 8 - (1 - win.popupEntrance) * Theme.shiftPopup
        opacity: win.popupOpacity
        transformOrigin: Item.Top
        scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
        Accessible.role: Accessible.Pane
        Accessible.name: I18n.t("priv.title")

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: bodyText
            x: win.padding
            y: win.padding
            width: parent.width - 2 * win.padding
            spacing: 6

            Label {
                height: 22
                verticalAlignment: Text.AlignVCenter
                font.pixelSize: Theme.letter(15)
                font.weight: Font.Bold
                text: I18n.t("priv.in_use")
            }

            Repeater {
                model: Privacy.usages

                Item {
                    id: row
                    required property var modelData
                    required property int index
                    width: bodyText.width
                    height: Math.max(44, texts.implicitHeight + 10)

                    Rectangle {
                        id: bubble
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32
                        height: 32
                        radius: 16
                        color: Qt.alpha(Theme.coral, 0.16)
                        border.width: 1
                        border.color: Qt.alpha(Theme.coral, 0.45)
                        IcoShare {
                            anchors.centerIn: parent
                            visible: row.modelData.kindName === "screen" && row.modelData.keyName !== "recording"
                        }
                        IcoRecord {
                            anchors.centerIn: parent
                            visible: row.modelData.keyName === "recording"
                        }
                        IcoCamera {
                            anchors.centerIn: parent
                            visible: row.modelData.kindName === "cameraDevice"
                        }
                        IcoMicro {
                            anchors.centerIn: parent
                            visible: row.modelData.kindName === "mic"
                            muted: row.modelData.muted
                        }
                    }

                    Column {
                        id: texts
                        anchors.left: bubble.right
                        anchors.leftMargin: 10
                        anchors.right: actionName.visible ? actionName.left : parent.right
                        anchors.rightMargin: actionName.visible ? 8 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Label {
                            width: parent.width
                            text: row.modelData.app
                        }
                        Label {
                            width: parent.width
                            kindName: "meta"
                            font.pixelSize: Theme.letter(12)
                            visible: text !== ""
                            text: row.modelData.detailText
                        }
                        Label {
                            width: parent.width
                            visible: row.modelData.actionName === ""
                            kindName: "meta"
                            font.pixelSize: Theme.letter(12)
                            wrapMode: Text.WordWrap
                            elide: Text.ElideNone
                            text: I18n.t("priv.from_app")
                        }
                    }

                    ButtonPill {
                        id: actionName
                        visible: row.modelData.actionName !== ""
                        focus: row.index === win.firstAction
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: row.modelData.actionName === "stop" ? I18n.t("priv.stop") : (row.modelData.muted ? I18n.t("priv.unmute") : I18n.t("cc.mute"))
                        Accessible.name: label + ": " + row.modelData.app
                        onPressed: {
                            Sounds.playSound("toggle")
                            Privacy.act(row.modelData)
                        }
                    }
                }
            }

            Divider {
                visible: Privacy.hasMicrophone
                above: 2
                below: 2
            }
            RowAccess {
                visible: Privacy.hasMicrophone
                label: I18n.t("priv.settings_sound")
                onEnable: {
                    var p = ShellState.privacyScreen
                    ShellState.closePrivacy(true)
                    ShellState.open("audio", p)
                }
                IcoAudio {
                    anchors.centerIn: parent
                    volume: 60
                }
            }
        }
    }
}
