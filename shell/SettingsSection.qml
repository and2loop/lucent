// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Column {
    id: section

    property int idx: 0
    property string heading: ""
    default property alias groups: bodyText.data
    readonly property bool display: {
        for (var i = 0; i < bodyText.children.length; i++)
            if (bodyText.children[i].display === true)
                return true
        return false
    }

    visible: display && (ShellState.settingsQuery.trim() !== "" || ShellState.settingsSection === idx)
    width: parent ? parent.width : 0
    spacing: 10

    Label {
        x: 2
        kindName: "hero"
        text: section.heading
    }
    Column {
        id: bodyText
        width: parent.width
        spacing: 10
    }
}
