// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    property real above: 3
    property real below: 9
    width: parent ? parent.width : 0
    implicitHeight: above + 1 + below

    Rectangle {
        y: parent.above
        width: parent.width
        height: 1
        color: Theme.divider
    }
}
