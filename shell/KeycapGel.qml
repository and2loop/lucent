// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: keycap

    property string label: ""

    implicitWidth: Math.max(22, letter.implicitWidth + 12)
    width: implicitWidth
    height: 20
    radius: 6
    antialiasing: true
    border.width: 1
    border.color: Theme.keyBorder
    gradient: Gradient {
        GradientStop { position: 0.0; color: Theme.kbdTop }
        GradientStop { position: 0.48; color: Theme.kbdMiddle }
        GradientStop { position: 0.52; color: Theme.kbdBottom }
        GradientStop { position: 1.0; color: Theme.kbdEnd }
    }

    Rectangle {
        x: 3
        y: 1
        width: Math.max(0, parent.width - 6)
        height: 1
        radius: 0.5
        color: Theme.kbdShine
    }

    Rectangle {
        x: 4
        y: parent.height - 2
        width: Math.max(0, parent.width - 8)
        height: 1
        radius: 0.5
        color: Theme.kbdCaustic
    }

    Label {
        id: letter
        anchors.centerIn: parent
        mono: true
        kindName: "meta"
        color: Theme.text
        font.weight: Font.DemiBold
        text: keycap.label
    }
}
