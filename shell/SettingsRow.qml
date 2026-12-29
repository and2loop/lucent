// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: row

    property string heading: ""
    property string detailText: ""
    property var keywords: []
    property string synonyms: ""
    property bool available: true
    property bool below: false
    default property alias control: gap.data
    // Controls too wide to share a line with their label (large text) move under it.
    readonly property bool stacked: below || gap.childrenRect.width > width * 0.56
    readonly property bool display: available && ShellState.settingMatches(keywords, synonyms)

    visible: display
    width: parent ? parent.width : 0
    implicitHeight: stacked ? texts.implicitHeight + gap.height + 30
        : Math.max(texts.implicitHeight, gap.height) + 18

    Rectangle {
        visible: row.y > 0.5
        x: 14
        width: parent.width - 28
        height: 1
        color: Theme.divider
    }
    Column {
        id: texts
        x: 14
        y: row.stacked ? 11 : Math.round((row.height - height) / 2)
        width: row.stacked ? parent.width - 28 : Math.max(80, parent.width - gap.width - 42)
        Label {
            width: parent.width
            visible: text !== ""
            text: row.heading
            wrapMode: Text.WordWrap
        }
        Label {
            width: parent.width
            kindName: "meta"
            visible: text !== ""
            text: row.detailText
            wrapMode: Text.WordWrap
        }
    }
    Item {
        id: gap
        x: row.stacked ? 14 : parent.width - width - 14
        y: row.stacked ? texts.y + texts.implicitHeight + 8 : Math.round((row.height - height) / 2)
        width: row.below ? parent.width - 28 : childrenRect.width
        height: childrenRect.height
    }
}
