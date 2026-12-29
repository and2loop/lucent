// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Row {
    id: ico

    property string mode: "extend"
    property color color: Theme.text
    property int sizeClass: 20

    spacing: 2
    Accessible.role: Accessible.Graphic
    Accessible.ignored: true

    IcoScreen {
        width: ico.sizeClass
        height: ico.sizeClass
        color: ico.color
        opacity: ico.mode === "external" ? 0.3 : 1
        dot: ico.mode === "mirror"
        dotColor: ico.color
    }
    IcoScreen {
        width: ico.sizeClass
        height: ico.sizeClass
        color: ico.color
        opacity: ico.mode === "laptop" ? 0.3 : 1
        dot: ico.mode === "mirror"
        dotColor: ico.color
    }
}
