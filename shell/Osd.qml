// SPDX-License-Identifier: GPL-3.0-or-later
// The volume, brightness and power profile indicator.

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Services.UPower
import Quickshell.Wayland

PanelWindow {
    id: win

    required property string outputName

    anchors {
        bottom: true
    }
    readonly property int maximumWidth: 360
    readonly property int boxHeight: 52
    readonly property int shadowMargin: 40

    readonly property bool hasDock: ShellState.docks[outputName] === true

    readonly property bool hasShelf: ShellState.clipboardOpen && ShellState.clipboardScreen === outputName
    readonly property int separation: hasShelf ? 12 + 252 + 14 : (hasDock ? 8 + 62 + 14 : 28)

    implicitWidth: maximumWidth + 2 * shadowMargin
    implicitHeight: boxHeight + shadowMargin + separation
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property bool motion: !Theme.reduceMotion
    property real appearance: 0
    readonly property bool reallyVisible: appearance > 0.5

    BackgroundEffect.blurRegion: Region {
        item: win.reallyVisible ? Theme.blurZone(glass) : null
        radius: glass.cornerRadius
    }

    mask: Region {}

    readonly property string kindName: ShellState.osdKind
    readonly property bool isBrightness: kindName === "brightness"
    readonly property bool hasBar: kindName === "volume" || isBrightness
    readonly property int val: isBrightness ? Math.max(0, ShellState.osdBrightness)
        : (ShellState.muted ? 0 : Math.max(0, ShellState.volume))
    readonly property bool muteMicrophone: ShellState.osdMicMuted
    readonly property bool plugged: ShellState.pluggedIn

    readonly property bool chargeStopped: ShellState.upowerState === UPowerDeviceState.PendingCharge
        || ShellState.upowerState === UPowerDeviceState.FullyCharged

    property real yields: 0
    property real strike: 0
    property real level: 0
    property real leap: 1
    property real dropSize: 0
    property real dropAlpha: 0
    property real dropPhase: 1
    readonly property real dropPosition: dropSize + (dropAlpha - dropSize) * dropPhase
    property string _previousKind: ""

    Component.onCompleted: display()
    Connections {
        target: ShellState
        function onOsdRevisionChanged() {
            win.display()
        }
    }
    function display() {
        var followed = appearance > 0.5 && _previousKind === kindName
        _previousKind = kindName
        hideAnim.stop()
        if (appearance < 1)
            openAnim.start()
        wait.restart()

        if (ShellState.osdLimit !== 0 && motion)
            yieldAnim.restart()
        if (kindName === "mic") {
            strikeAnimation.stop()
            if (!followed)
                strike = 0
            strikePause.duration = muteMicrophone && motion ? 80 : 0
            numberStrike.to = muteMicrophone ? 1 : 0
            strikeAnimation.start()
        } else if (kindName === "charge") {
            levelAnimation.stop()
            if (!followed)
                level = plugged && motion ? 0.12 : Math.max(0, ShellState.batteryInfo) / 100
            levelAnimation.start()
        } else if (kindName === "didCopy") {
            leapAnimation.stop()
            leap = motion ? 0 : 1
            leapAnimation.start()
        } else if (kindName === "profile") {

            var fromValue = followed ? dropPosition : ShellState.osdPreviousProfile
            dropAnim.stop()
            dropPhase = 0
            dropSize = fromValue
            dropAlpha = ShellState.osdProfile
            dropPause.duration = !followed && motion ? 160 : 0
            dropAnim.start()
        }
    }
    SequentialAnimation {
        id: yieldAnim
        NumberAnimation { target: win; property: "yields"; to: 1; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        NumberAnimation { target: win; property: "yields"; to: 0; duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    SequentialAnimation {
        id: strikeAnimation
        PauseAnimation { id: strikePause }
        NumberAnimation { id: numberStrike; target: win; property: "strike"; duration: win.motion ? Theme.durShort : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    SequentialAnimation {
        id: levelAnimation
        PauseAnimation { duration: win.motion ? Theme.durTap : 0 }
        NumberAnimation { target: win; property: "level"; to: Math.max(0, ShellState.batteryInfo) / 100; duration: win.motion ? Theme.durLong : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    NumberAnimation {
        id: leapAnimation
        target: win
        property: "leap"
        to: 1
        duration: win.motion ? Theme.durMedium : 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveBounce
    }
    SequentialAnimation {
        id: dropAnim
        PauseAnimation { id: dropPause }
        NumberAnimation { target: win; property: "dropPhase"; from: 0; to: 1; duration: win.motion ? Theme.durLong : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
    }
    Timer {
        id: wait
        interval: 1400
        onTriggered: hideAnim.start()
    }
    NumberAnimation {
        id: openAnim
        target: win
        property: "appearance"
        to: 1
        duration: win.motion ? Theme.durShort : 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveBounce
    }
    SequentialAnimation {
        id: hideAnim
        NumberAnimation {
            target: win
            property: "appearance"
            to: 0
            duration: win.motion ? Theme.durShort : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
        ScriptAction {
            script: ShellState.osdLive = false
        }
    }

    property real smoothValue: val
    Behavior on smoothValue {
        enabled: win.motion && win.reallyVisible
        NumberAnimation { duration: Theme.durTone; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }

    Glass {
        alpha: Theme.menuOpacity
        id: glass
        elevation: 1
        cornerRadius: win.hasBar ? Theme.capsule(height) : Theme.menuRadius
        revive: false
        width: win.kindName === "profile" ? 264 : (win.hasBar ? 232 : Math.ceil(valueText.implicitWidth) + 40)
        height: win.hasBar ? 38 : win.boxHeight
        x: Math.round((win.width - width) / 2)

        y: win.shadowMargin + win.boxHeight - height + (1 - win.appearance) * 10
        opacity: Math.max(0, Math.min(1, win.appearance))
        Behavior on width {
            enabled: win.motion && win.reallyVisible
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }
        transform: [
            Scale { origin.x: glass.width / 2; xScale: 1 + 0.025 * win.yields },
            Translate { x: 5 * win.yields * ShellState.osdLimit }
        ]

        Item {
            anchors.fill: parent
            visible: win.hasBar

            Item {
                id: iconName
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                IcoAudio {
                    visible: !win.isBrightness
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    volume: Math.max(0, ShellState.volume)
                    mute: ShellState.muted || ShellState.volume <= 0
                }
                IcoBrightness {
                    visible: win.isBrightness
                    anchors.centerIn: parent
                    scale: 1.3
                }
            }

            Slider {
                anchors.left: iconName.right
                anchors.leftMargin: 10
                anchors.right: figure.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                compact: true
                thickness: 14
                diameter: 16
                label: win.isBrightness ? I18n.t("cc.brightness") : (ShellState.muted ? I18n.t("osd.muted") : I18n.t("cc.volume"))
                paddingColor: win.isBrightness ? Theme.sunAmber : (ShellState.muted ? Theme.liquidMute : Theme.primary)
                val: win.smoothValue
            }
            Label {
                id: figure
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                width: measure.advanceWidth
                horizontalAlignment: Text.AlignRight
                mono: true
                font.weight: Font.Bold
                text: win.val + " %"
                TextMetrics {
                    id: measure
                    font: figure.font
                    text: "100 %"
                }
            }
        }

        Row {
            id: valueText
            anchors.centerIn: parent
            visible: !win.hasBar && win.kindName !== "profile"
            spacing: 11

            Item {
                visible: win.kindName === "mic"
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                IcoGlyph {
                    kindName: "mic"
                    width: 22
                    height: 22
                    thickness: 1.8
                }
                Shape {
                    visible: win.strike > 0.01
                    width: 24
                    height: 24
                    scale: 22 / 24
                    transformOrigin: Item.TopLeft
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.coral
                        strokeWidth: 2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        startX: 4
                        startY: 4
                        PathLine { x: 4 + 16 * win.strike; y: 4 + 16 * win.strike }
                    }
                }
            }
            Item {
                visible: win.kindName === "charge"
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 14
                Rectangle {
                    width: 21
                    height: 14
                    radius: 3.5
                    color: "transparent"
                    border.width: 1.6
                    border.color: Theme.text
                }
                Rectangle { x: 22; y: 4; width: 2; height: 6; radius: 1; color: Theme.text }
                Rectangle {
                    x: 3
                    y: 3
                    width: Math.max(1.5, 15 * win.level)
                    height: 8
                    radius: 1.5
                    color: win.plugged ? Theme.toggleOn : Theme.stackColor(ShellState.batteryInfo, Theme.toggleOn)
                }
            }
            Text {
                visible: win.kindName === "didCopy" && ShellState.osdEmoji
                anchors.verticalCenter: parent.verticalCenter
                text: ShellState.osdText
                font.pixelSize: Theme.letter(26)
                opacity: Math.min(1, win.leap * 2)
                scale: 0.8 + 0.2 * win.leap
                transform: Translate { y: -34 * (1 - win.leap) }
            }
            Label {
                visible: win.kindName === "didCopy" && !ShellState.osdEmoji
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 220)
                elide: Text.ElideRight
                maximumLineCount: 1
                mono: true
                font.weight: Font.Bold
                text: ShellState.osdText
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                font.weight: Font.Bold
                text: win.kindName === "mic" ? (win.muteMicrophone ? I18n.t("osd.mic_mute") : I18n.t("osd.mic_active"))
                    : win.kindName === "charge" ? (win.plugged ? (win.chargeStopped ? I18n.t("osd.plugged") : I18n.t("osd.charging")) : I18n.t("osd.battery"))
                        + " · " + Math.max(0, ShellState.batteryInfo) + " %"
                    : I18n.t("osd.copied")
            }
        }

        Item {
            id: profiles
            anchors.fill: parent
            anchors.margins: 6
            visible: win.kindName === "profile"
            readonly property real gap: (264 - 12) / 3
            readonly property real stretched: Math.sin(Math.PI * Math.max(0, Math.min(1, win.dropPhase)))

            Rectangle {
                x: win.dropPosition * profiles.gap
                width: profiles.gap
                height: parent.height
                radius: 13
                border.width: 1
                border.color: Theme.profileDropBorder
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.night ? Qt.alpha(Theme.aeroBlue, 0.33) : Theme.profileDropGlow }
                    GradientStop { position: 1.0; color: Qt.alpha(Theme.aeroBlue, Theme.night ? 0.13 : 0.5) }
                }
                transform: Scale {
                    origin.x: profiles.gap / 2
                    origin.y: 20
                    xScale: 1 + 0.14 * profiles.stretched * Math.min(1, Math.abs(win.dropAlpha - win.dropSize))
                    yScale: 1 - 0.14 * profiles.stretched * Math.min(1, Math.abs(win.dropAlpha - win.dropSize))
                }
            }
            Repeater {
                model: [["saving", I18n.t("osd.saving")], ["balancedMode", I18n.t("energy.balanced")], ["performance", I18n.t("energy.performance")]]
                Item {
                    required property var modelData
                    required property int index
                    x: index * profiles.gap
                    width: profiles.gap
                    height: profiles.height
                    Accessible.role: Accessible.StaticText
                    Accessible.name: modelData[1]
                    Accessible.ignored: index !== ShellState.osdProfile
                    IcoGlyph {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        thickness: 1.8
                        kindName: parent.modelData[0]
                        color: Math.abs(win.dropPosition - parent.index) < 0.5 ? Theme.text : Theme.dimmed
                    }
                }
            }
        }
    }
}
