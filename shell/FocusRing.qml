// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: ring

    property bool display: false
    property real cornerRadius: 8
    property real slack: 2

    anchors.fill: parent
    anchors.margins: -slack
    radius: cornerRadius + slack
    color: "transparent"
    border.width: Theme.focusWidth
    border.color: Theme.focusRing
    opacity: display ? 1 : 0
    visible: opacity > 0.01
    z: 50
    Behavior on opacity {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
    }
    Accessible.ignored: true

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: ring.radius + 2
        color: "transparent"
        border.width: 2
        border.color: Qt.alpha(Theme.aeroBlue, Theme.night ? 0.30 : 0.26)
    }
}
