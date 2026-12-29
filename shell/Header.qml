// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: headerRow

    property string eyebrow: ""
    property string heading: ""
    property bool mono: false
    property string detailText: ""
    property string context: ""
    default property alias actionName: gap.data

    width: parent ? parent.width : 0
    implicitHeight: Math.max(columnIndex.implicitHeight, gap.childrenRect.height) + 11

    Column {
        id: columnIndex
        x: 2
        y: 1
        width: headerRow.width - 4 - (gap.childrenRect.width > 0 ? gap.childrenRect.width + 10 : 0)
        spacing: 2

        Label {
            width: parent.width
            kindName: "eyebrow"
            text: headerRow.eyebrow
        }
        Row {
            width: parent.width
            spacing: 0
            Label {
                id: hero
                width: Math.min(implicitWidth, parent.width - extra.implicitWidth)
                kindName: "hero"
                mono: headerRow.mono
                text: headerRow.heading
                lineHeight: 1.12
            }
            Label {
                id: extra
                anchors.baseline: hero.baseline
                visible: headerRow.detailText !== ""
                color: Theme.dimmed
                text: headerRow.detailText
            }
        }
        Label {
            width: parent.width
            visible: headerRow.context !== ""
            kindName: "meta"
            text: headerRow.context
            wrapMode: Text.WordWrap
            maximumLineCount: 2
        }
    }

    Item {
        id: gap
        anchors.right: parent.right
        anchors.rightMargin: 2
        y: (columnIndex.implicitHeight - childrenRect.height) / 2 + 1
        width: childrenRect.width
        height: childrenRect.height
    }
}
