// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// A pill showing the current value; opens a scrollable list underneath.
Item {
    id: choice

    property string label: ""
    property var options: [] // [{ value, text }]
    property var val
    property string emptyText: ""
    property bool open: false
    signal pick(var v)

    readonly property string current: {
        for (var i = 0; i < options.length; i++)
            if (options[i].value === val)
                return options[i].text
        var shown = String(val === undefined || val === null ? "" : val)
        return shown !== "" ? shown : emptyText
    }
    readonly property int rowHeight: Math.max(30, Theme.letter(30))

    width: Theme.letter(250)
    implicitHeight: head.height + (open ? list.height + 6 : 0)
    onVisibleChanged: if (!visible) open = false

    ButtonPill {
        id: head
        width: parent.width
        implicitHeight: Math.max(28, Theme.letter(28))
        label: choice.current + (choice.open ? "  ▴" : "  ▾")
        Accessible.name: choice.label + ": " + choice.current
        onPressed: choice.open = !choice.open
    }

    Rectangle {
        visible: choice.open
        y: head.height + 6
        width: parent.width
        height: Math.min(6, choice.options.length) * choice.rowHeight + 8
        radius: Theme.cardRadius
        color: Theme.tooltip
        border.width: 1
        border.color: Theme.controlBorder
        id: list

        ListView {
            id: rows
            anchors.fill: parent
            anchors.margins: 4
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: choice.options
            delegate: Rectangle {
                id: entry
                required property var modelData
                readonly property bool chosen: modelData.value === choice.val
                width: rows.width
                height: choice.rowHeight
                radius: height / 2
                color: area.containsMouse || activeFocus ? Theme.hover : "transparent"
                activeFocusOnTab: choice.open
                Accessible.role: Accessible.RadioButton
                Accessible.name: modelData.text
                Accessible.checked: chosen
                Accessible.onPressAction: confirm()
                Keys.onReturnPressed: confirm()
                Keys.onSpacePressed: confirm()
                Keys.onEscapePressed: choice.open = false
                function confirm() {
                    choice.open = false
                    Sounds.playSound("toggle")
                    choice.pick(modelData.value)
                }
                Label {
                    x: 12
                    width: parent.width - 36
                    anchors.verticalCenter: parent.verticalCenter
                    text: entry.modelData.text
                    font.weight: entry.chosen ? Font.Bold : Font.Normal
                }
                IcoGlyph {
                    visible: entry.chosen
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    kindName: "check"
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: entry.confirm()
                }
            }
        }
    }
}
