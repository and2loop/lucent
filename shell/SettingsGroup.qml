// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: group

    default property alias rows: columnIndex.data
    readonly property bool display: {
        for (var i = 0; i < columnIndex.children.length; i++)
            if (columnIndex.children[i].display === true)
                return true
        return false
    }

    visible: display
    width: parent ? parent.width : 0
    implicitHeight: columnIndex.implicitHeight
    radius: Theme.cardRadius
    color: Theme.tilePane
    border.width: 1
    border.color: Theme.tileBorder

    Column {
        id: columnIndex
        width: parent.width
    }
}
