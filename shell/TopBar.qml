// SPDX-License-Identifier: GPL-3.0-or-later
// The bar at the top of each display: start orb, focused window, clock and status.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    anchors {
        top: true
        left: true
        right: true
    }
    readonly property string shape: Theme.bar
    readonly property bool isCapsule: shape === "capsule"
    readonly property bool isEdge: shape === "edge"
    readonly property int topGap: Theme.barTopMargin
    readonly property int sideGap: Theme.barSideMargin
    readonly property int bodyHeight: Theme.barHeight
    readonly property int glassHeight: isEdge ? 46 : bodyHeight
    readonly property int exclusive: Theme.barExclusive
    readonly property int shadowMargin: 20
    readonly property var edgeStrips: [10, 7, 5, 4, 3, 2, 1, 1]
    implicitHeight: topGap + glassHeight + shadowMargin
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: exclusive
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    Item {
        id: entryArea
        x: 0
        y: 0
        width: bar.width
        height: bar.exclusive
    }

    Item {
        id: blurBodyEdge
        x: 0
        y: glass.y
        width: bar.width
        height: 33
    }
    Repeater {
        id: leftRepeater
        model: bar.edgeStrips
        Item {
            required property int index
            required property int modelData
            x: 0
            y: glass.y + 33 + index
            width: modelData
            height: 1
        }
    }
    Repeater {
        id: rightRepeater
        model: bar.edgeStrips
        Item {
            required property int index
            required property int modelData
            x: bar.width - modelData
            y: glass.y + 33 + index
            width: modelData
            height: 1
        }
    }

    BackgroundEffect.blurRegion: Region {
        item: bar.isEdge ? Theme.blurZone(blurBodyEdge) : Theme.blurZone(glass)
        radius: bar.isCapsule ? 17 : 0
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(0)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(1)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(2)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(3)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(4)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(5)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(6)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(leftRepeater.itemAt(7)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(0)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(1)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(2)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(3)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(4)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(5)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(6)) : null }
        Region { item: bar.isEdge ? Theme.blurZone(rightRepeater.itemAt(7)) : null }
    }
    mask: Region { item: entryArea }

    readonly property string outputName: modelData ? modelData.name : ""

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    function launch(order) {
        Quickshell.execDetached(order)
    }

    property real low: 1
    Component.onCompleted: if (Entrance.isActive) {
        low = 0
        lowBatteryPulse.start()
    }
    SequentialAnimation {
        id: lowBatteryPulse
        PauseAnimation { duration: Entrance.breather + Theme.durTone }
        NumberAnimation { target: bar; property: "low"; to: 1; duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }

    Glass {
        alpha: Theme.barOpacity
        id: glass
        barShadow: true
        edge: bar.isEdge
        opacity: bar.low
        x: bar.sideGap
        y: bar.topGap - (bar.topGap + bar.glassHeight) * (1 - bar.low)
        width: bar.width - 2 * bar.sideGap
        height: bar.glassHeight
        attached: !bar.isCapsule
        cornerRadius: bar.isCapsule ? 17 : 0
        elevation: 1

        Item {
            id: contentBar
            x: 0
            y: 0
            width: parent.width
            height: bar.bodyHeight

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            StartOrb {
                screenName: bar.outputName
            }
            AppIndicator {
                anchors.verticalCenter: parent.verticalCenter
                screenName: bar.outputName
            }
        }

        Rectangle {
            id: clockBlock
            Component.onCompleted: ShellState.annotateButton("calendar", bar.outputName, clockBlock)
            anchors.centerIn: parent
            width: clockLabel.implicitWidth + 24
            height: 26
            radius: 9
            readonly property bool isOpen: ShellState.calendarOpen && ShellState.calendarScreen === bar.outputName
            color: isOpen ? Theme.accentSoft : (clockArea.containsMouse ? Theme.hover : "transparent")
            Behavior on color {
                enabled: !Theme.reduceMotion
                ColorAnimation { duration: Theme.durTone }
            }
            Text {
                id: clockLabel
                anchors.centerIn: parent
                text: clock.date.toLocaleString(Qt.locale(I18n.language === "es" ? "es_ES" : "en_GB"), "ddd d MMM") + "  " + Theme.timeText(clock.date)
                color: Theme.text
                font.family: Paths.fontName
                font.pixelSize: Theme.letter(14)
                font.bold: true
            }
            MouseArea {
                id: clockArea
                anchors.fill: parent
                anchors.topMargin: -(Theme.barTopMargin + 4)
                anchors.bottomMargin: -4
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: Sounds.playSound("hover")
                onClicked: ShellState.pressCalendar(bar.outputName)
            }
        }

        Item {
            id: borderReveal
            readonly property int dwell: Theme.durShort
            property bool fired: false
            property bool cooling: false
            property real charge: 0
            x: clockBlock.x - 8
            y: -bar.topGap
            width: clockBlock.width + 16
            height: 2

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.max(0, parent.width * borderReveal.charge)
                height: 2
                radius: 1
                visible: borderReveal.charge > 0
                opacity: 0.35 + 0.65 * borderReveal.charge
                color: Theme.aeroBlue
            }
            NumberAnimation {
                id: charging
                target: borderReveal
                property: "charge"
                from: 0
                to: 1
                duration: Theme.reduceMotion ? 1 : borderReveal.dwell
            }
            Timer {
                id: waitBorder
                interval: borderReveal.dwell
                onTriggered: {
                    if (borderReveal.cooling || borderReveal.fired)
                        return
                    borderReveal.fired = true
                    borderReveal.cooling = true
                    cooldown.restart()
                    Sounds.playSound("panel_open")
                    bar.launch([Paths.niri, "msg", "action", "toggle-overview"])
                }
            }
            Timer {
                id: cooldown
                interval: 600
                onTriggered: borderReveal.cooling = false
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
                onEntered: {
                    if (borderReveal.cooling)
                        return
                    charging.restart()
                    waitBorder.restart()
                }
                onExited: {
                    waitBorder.stop()
                    charging.stop()
                    borderReveal.charge = 0
                    borderReveal.fired = false
                }
            }
        }

        ButtonDesktop {
            anchors.top: parent.top
            anchors.right: parent.right
            height: bar.bodyHeight
        }

        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Tray {
                id: tray
                screenName: bar.outputName
                anchors.verticalCenter: parent.verticalCenter
            }
            Row {
                id: controls
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Rectangle {
                    id: recordingChip
                    visible: ShellState.isRecording
                    anchors.verticalCenter: parent.verticalCenter
                    width: recordingRow.implicitWidth + 20
                    height: 26
                    radius: height / 2
                    color: recordingArea.pressed ? Theme.pressed : (recordingArea.containsMouse ? Theme.hover : Qt.alpha(Theme.coral, 0.16))
                    border.width: 1
                    border.color: Qt.alpha(Theme.coral, 0.55)
                    readonly property int seconds: ShellState.isRecording
                        ? Math.max(0, Math.floor(clockRecording.date.getTime() / 1000 - ShellState.grabOffset)) : 0
                    readonly property string elapsed: {
                        var h = Math.floor(seconds / 3600)
                        var m = Math.floor(seconds % 3600 / 60)
                        var s = seconds % 60
                        var mm = (m < 10 ? "0" : "") + m
                        var ss = (s < 10 ? "0" : "") + s
                        return h > 0 ? h + ":" + mm + ":" + ss : mm + ":" + ss
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.t("bar.recording", { time: elapsed })
                    Accessible.description: I18n.t("bar.stop_recording")
                    Accessible.onPressAction: ShellState.stopRecording()
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTone }
                    }
                    SystemClock {
                        id: clockRecording
                        enabled: ShellState.isRecording
                        precision: SystemClock.Seconds
                    }
                    Row {
                        id: recordingRow
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {
                            id: dotRecording
                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            radius: 4
                            color: Theme.coralText
                            SequentialAnimation on opacity {
                                running: recordingChip.visible && !Theme.reduceMotion
                                loops: Animation.Infinite
                                NumberAnimation { from: 1; to: 0.35; duration: Theme.durScene; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                                NumberAnimation { from: 0.35; to: 1; duration: Theme.durScene; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: recordingChip.elapsed
                            color: Theme.coralText
                            font.family: Paths.fontMono
                            font.pixelSize: Theme.letter(12)
                            font.bold: true
                        }
                    }
                    MouseArea {
                        id: recordingArea
                        anchors.fill: parent
                        anchors.topMargin: -(Theme.barTopMargin + 4)
                        anchors.bottomMargin: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: Sounds.playSound("hover")
                        onClicked: ShellState.stopRecording()
                    }
                    Tooltip {
                        goal: recordingChip
                        isHovered: recordingArea.containsMouse
                        label: I18n.t("bar.stop_recording")
                    }
                }

                Rectangle {
                    id: privacyChip
                    Component.onCompleted: ShellState.annotateButton("privacy", bar.outputName, privacyChip)
                    visible: Privacy.inUse
                    anchors.verticalCenter: parent.verticalCenter
                    width: privacyRow.implicitWidth + 20
                    height: 26
                    radius: height / 2
                    readonly property bool isActive: ShellState.privacyOpen && ShellState.privacyScreen === bar.outputName
                    color: privacyArea.pressed ? Theme.pressed : (privacyArea.containsMouse || isActive ? Theme.hover : Qt.alpha(Theme.coral, 0.16))
                    border.width: 1
                    border.color: isActive ? Theme.indicator : Qt.alpha(Theme.coral, 0.55)
                    function pushDown() {
                        ShellState.pressPrivacy(bar.outputName, privacyChip.mapToItem(null, privacyChip.width / 2, 0).x)
                    }
                    onVisibleChanged: {
                        if (visible && !Theme.reduceMotion)
                            ringPrivacy.restart()
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.t("bar.privacy", { text: Privacy.summaryText })
                    Accessible.description: I18n.t("bar.privacy_desc")
                    Accessible.onPressAction: privacyChip.pushDown()
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTone }
                    }
                    Row {
                        id: privacyRow
                        anchors.centerIn: parent
                        spacing: 5
                        Item {
                            width: 8
                            height: 16
                            Rectangle {
                                id: ringDot
                                anchors.centerIn: parent
                                width: 8
                                height: 8
                                radius: 4
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.coralText
                                opacity: 0
                                ParallelAnimation {
                                    id: ringPrivacy
                                    NumberAnimation { target: ringDot; property: "scale"; from: 1; to: 2.4; duration: Theme.durScene; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                                    NumberAnimation { target: ringDot; property: "opacity"; from: 0.7; to: 0; duration: Theme.durScene; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                                }
                            }
                            Rectangle {
                                anchors.centerIn: parent
                                width: 8
                                height: 8
                                radius: 4
                                color: Privacy.hasDisplays || Privacy.hasCamera || !Privacy.microphoneMuted ? Theme.coralText : "transparent"
                                border.width: 2
                                border.color: Theme.coralText
                            }
                        }
                        IcoShare {
                            visible: Privacy.hasDisplays
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.coralText
                        }
                        IcoCamera {
                            visible: Privacy.hasCamera
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.coralText
                        }
                        IcoMicro {
                            visible: Privacy.hasMicrophone
                            anchors.verticalCenter: parent.verticalCenter
                            muted: Privacy.microphoneMuted
                            color: Theme.coralText
                        }
                    }
                    MouseArea {
                        id: privacyArea
                        anchors.fill: parent
                        anchors.topMargin: -(Theme.barTopMargin + 4)
                        anchors.bottomMargin: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: Sounds.playSound("hover")
                        onClicked: privacyChip.pushDown()
                    }
                    Tooltip {
                        goal: privacyChip
                        isHovered: privacyArea.containsMouse && !ShellState.panelOpen && !privacyChip.isActive
                        label: Privacy.tooltip
                    }
                }

                CapsuleControl {
                    anchors.verticalCenter: parent.verticalCenter
                    screenName: bar.outputName
                }
            }
        }
        }
    }
}
