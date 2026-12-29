// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell

Item {
    id: tile

    property string label: ""
    property string iconName: ""
    property Component glyph: null
    property bool isFocused: area.containsMouse || activeFocus
    signal pressed
    signal menuRequested(real px, real py)

    activeFocusOnTab: true
    Keys.onReturnPressed: tile.pressed()
    Keys.onEnterPressed: tile.pressed()
    Keys.onSpacePressed: tile.pressed()
    Keys.onMenuPressed: event => {
        tile.menuRequested(tile.width / 2, tile.height)
        event.accepted = true
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_F10 && (event.modifiers & Qt.ShiftModifier)) {
            tile.menuRequested(tile.width / 2, tile.height)
            event.accepted = true
        }
    }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: tile.pressed()

    readonly property bool motion: !Theme.reduceMotion
    readonly property string iconSource: iconName === "" ? ""
        : (iconName.indexOf("/") === 0 ? "file://" + iconName
        : (iconName.indexOf("image:") === 0 ? iconName : Quickshell.iconPath(iconName, true)))
    readonly property bool hasImage: glyph === null && iconSource !== "" && img.status !== Image.Error

    implicitWidth: 80
    implicitHeight: Math.max(68, name.y + name.implicitHeight + 3)

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: Theme.cardRadius + 2
        color: Theme.shine
        opacity: tile.isFocused ? 0.38 : 0
        visible: opacity > 0.01
        Behavior on opacity {
            enabled: tile.motion
            NumberAnimation { duration: 160 }
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: tile.isFocused ? Theme.accentSoft : "transparent"
        border.width: tile.isFocused ? 1 : 0
        border.color: Qt.alpha(Theme.aeroBlue, 0.7)
        Behavior on color {
            enabled: tile.motion
            ColorAnimation { duration: 140 }
        }
    }

    Item {
        id: faceIcon
        width: parent.width
        height: parent.height
        y: !tile.motion ? 0 : (area.pressed ? 1.5 : (tile.isFocused ? -2 : 0))
        scale: area.pressed && tile.motion ? 0.95 : 1
        Behavior on y {
            enabled: tile.motion
            NumberAnimation { duration: 140; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
        }
        Behavior on scale {
            enabled: tile.motion
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }

        Item {
            id: canvas
            anchors.horizontalCenter: parent.horizontalCenter
            y: 9
            width: 34
            height: 34

            Image {
                id: img
                anchors.fill: parent
                visible: tile.hasImage
                source: tile.glyph === null ? tile.iconSource : ""
                sourceSize: Qt.size(68, 68)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                asynchronous: true
            }

            Rectangle {
                anchors.fill: parent
                visible: tile.glyph !== null
                radius: 12
                color: Qt.alpha(Theme.aeroBlue, Theme.night ? 0.15 : 0.12)
                border.width: 1
                border.color: Theme.divider
                Loader {
                    anchors.centerIn: parent
                    sourceComponent: tile.glyph
                    scale: 1.55
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: tile.glyph === null && !tile.hasImage
                radius: 12
                color: Theme.accentSoft
                border.width: 1
                border.color: Qt.alpha(Theme.aeroBlue, 0.5)
                Text {
                    anchors.centerIn: parent
                    text: tile.label.charAt(0).toUpperCase()
                    color: Theme.link
                    font.family: Paths.fontName
                    font.pixelSize: Theme.letter(16)
                    font.weight: Font.Bold
                }
            }
        }
        // Long names take a second line rather than being cut at large text sizes.
        Label {
            id: name
            y: 47
            x: 4
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            font.pixelSize: Theme.letter(12)
            text: tile.label
        }
    }

    FocusRing {
        display: tile.activeFocus
        cornerRadius: Theme.cardRadius
        slack: 1
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: ev => ev.button === Qt.RightButton ? tile.menuRequested(ev.x, ev.y) : tile.pressed()
    }
}
