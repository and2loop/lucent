// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: headerRow

    property string heading: ""
    default property alias actionName: gap.data

    width: parent ? parent.width : 0
    implicitHeight: 38

    ButtonRound {
        id: backButton
        y: 2
        kindName: "chevronLeft"
        label: I18n.t("cc.return")
        onPressed: ShellState.subview = ""
    }
    Label {
        anchors.left: backButton.right
        anchors.leftMargin: 10
        anchors.right: gap.left
        anchors.rightMargin: 8
        anchors.verticalCenter: backButton.verticalCenter
        text: headerRow.heading
        font.weight: Font.Bold
    }
    Item {
        id: gap
        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: backButton.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }
}
