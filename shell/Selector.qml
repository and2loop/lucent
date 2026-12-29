// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: sel

    property var options: []
    property int current: -1
    property bool isOccupied: false
    property string label: ""
    signal choose(int idx)

    property int focusedOption: Math.max(0, current)
    onActiveFocusChanged: if (activeFocus) focusedOption = Math.max(0, current)
    function confirm(i) {
        if (isOccupied)
            return
        if (i !== current)
            Sounds.playSound("toggle")
        choose(i)
    }
    activeFocusOnTab: true
    Keys.onLeftPressed: focusedOption = Math.max(0, focusedOption - 1)
    Keys.onRightPressed: focusedOption = Math.min(options.length - 1, focusedOption + 1)
    Keys.onReturnPressed: confirm(focusedOption)
    Keys.onEnterPressed: confirm(focusedOption)
    Keys.onSpacePressed: confirm(focusedOption)
    Accessible.role: Accessible.Grouping
    Accessible.name: label
    Accessible.description: current >= 0 && current < options.length ? I18n.t("control.selected", { name: options[current] }) : ""
    Accessible.focusable: true

    width: parent ? parent.width : 0
    implicitHeight: 32
    radius: height / 2
    color: Theme.tooltip
    opacity: isOccupied || !enabled ? 0.55 : 1
    border.width: Theme.night ? 0 : 1
    border.color: Qt.alpha(Theme.mix(Theme.aeroBlue, Theme.shadowBlack, 0.4), 0.3)

    Rectangle {
        visible: sel.current >= 0
        readonly property real boxWidth: (sel.width - 6 - 3 * (sel.options.length - 1)) / Math.max(1, sel.options.length)
        x: 3 + sel.current * (boxWidth + 3)
        y: 3
        width: boxWidth
        height: sel.height - 6
        radius: height / 2
        color: "transparent"
        Relief {
            anchors.fill: parent
            radius: height / 2
            isOn: true
            flat: sel.isOccupied || !sel.enabled
        }
        Behavior on x {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
    }

    Row {
        x: 3
        y: 3
        spacing: 3
        Repeater {
            model: sel.options
            Item {
                id: op
                required property string modelData
                required property int index
                width: (sel.width - 6 - 3 * (sel.options.length - 1)) / Math.max(1, sel.options.length)
                height: sel.height - 6
                Accessible.role: Accessible.RadioButton
                Accessible.name: op.modelData
                Accessible.checkable: true
                Accessible.checked: op.index === sel.current
                Accessible.onPressAction: sel.confirm(op.index)

                Relief {
                    anchors.fill: parent
                    radius: height / 2
                    visible: op.index !== sel.current
                        && (zone.containsMouse || (sel.activeFocus && sel.focusedOption === op.index))
                    isHovered: true
                    sunken: zone.pressed
                }
                Label {
                    anchors.centerIn: parent
                    width: parent.width - 4
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 10
                    horizontalAlignment: Text.AlignHCenter
                    anchors.verticalCenterOffset: zone.pressed && !Theme.night ? 1 : 0
                    text: op.modelData
                    color: op.index === sel.current ? Theme.textOnAccent : Theme.text
                    font.weight: op.index === sel.current ? Font.Bold : Font.DemiBold
                }
                MouseArea {
                    id: zone
                    anchors.fill: parent
                    enabled: !sel.isOccupied
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sel.confirm(op.index)
                }
                FocusRing {
                    display: sel.activeFocus && sel.focusedOption === op.index
                    cornerRadius: height / 2
                    slack: 1
                }
            }
        }
    }
}
