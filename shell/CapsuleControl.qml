// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: capsule

    required property string screenName
    readonly property bool isActive: ShellState.panelOpen && ShellState.screenName === screenName

    Component.onCompleted: ShellState.annotateButton("panel", screenName, capsule)

    implicitWidth: row.width + 8
    implicitHeight: 26
    radius: height / 2
    color: area.pressed ? Theme.pressed : (isActive ? Theme.accentSoft : (area.containsMouse ? Theme.hover : "transparent"))
    border.width: isActive ? 1 : 0
    border.color: Theme.indicator
    activeFocusOnTab: true
    Keys.onReturnPressed: ShellState.toggleControl(screenName)
    Keys.onSpacePressed: ShellState.toggleControl(screenName)
    Accessible.role: Accessible.Button
    Accessible.name: I18n.t("cc.title")
    Accessible.onPressAction: ShellState.toggleControl(screenName)
    scale: area.pressed && !Theme.reduceMotion ? 0.94 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -(Theme.barTopMargin + 4)
        anchors.bottomMargin: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        onClicked: ShellState.toggleControl(capsule.screenName)
    }

    Row {
        id: row
        anchors.centerIn: parent

        Icon {
            tooltip: I18n.t("cc.wifi") + " · " + (!ShellState.wifi ? I18n.t("status.off")
                : (ShellState.ssid !== "" ? ShellState.ssid : I18n.t("cc.no_connection")))
            IcoNet {
                level: ShellState.wifiLevel
                dimmed: !ShellState.wifi
                bluetooth: ShellState.btConnected.length > 0
            }
        }
        Icon {
            tooltip: I18n.t("cc.volume") + (ShellState.volume < 0 ? "" : " · " + (ShellState.muted
                ? I18n.t("audio.muted") : ShellState.volume + " %"))
            onWheel: steps => ShellState.stepVolume(steps)
            IcoAudio {
                volume: Math.max(0, ShellState.volume)
                mute: ShellState.muted || ShellState.volume < 0
            }
        }
        Icon {
            tooltip: I18n.t("cc.brightness") + (ShellState.brightness < 0 ? "" : " · " + ShellState.brightness + " %")
            onWheel: steps => ShellState.stepBrightness(steps)
            IcoScreen {}
        }
        Icon {
            visible: ShellState.batteryPresent
            tooltip: ShellState.batteryInfo < 0 ? "" : I18n.t("energy.battery", { n: ShellState.batteryInfo })
                + (ShellState.batteryTimeRemaining !== "" ? " · " + ShellState.batteryTimeRemaining : "")
            IcoBattery {
                percent: ShellState.batteryInfo
                charging: ShellState.charging
                pluggedIn: ShellState.pluggedIn
            }
        }
    }

    component Icon: Item {
        id: iconName
        property string tooltip: ""
        signal wheel(int steps)
        default property alias drawing: canvas.data

        width: 30
        height: 26
        Item {
            id: canvas
            anchors.centerIn: parent
            width: childrenRect.width
            height: childrenRect.height
        }
        Wheel {
            id: accumulator
        }
        HoverHandler {
            id: over
            margin: 2
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: wheel => {
                var n = accumulator.steps(wheel)
                if (n !== 0)
                    iconName.wheel(n)
            }
        }
        Tooltip {
            goal: iconName
            isHovered: over.hovered && !ShellState.panelOpen
            label: iconName.tooltip
        }
    }

    FocusRing {
        display: capsule.activeFocus
        cornerRadius: capsule.radius
    }
}
