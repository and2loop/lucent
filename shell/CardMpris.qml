// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets

Column {
    id: card

    property bool panelVisible: ShellState.panelOpen && ShellState.subview === "audio"

    PlayerMpris { id: selection }
    readonly property int total: selection.total
    visible: total > 0
    width: parent ? parent.width : 0

    readonly property var player: selection.player
    readonly property int idx: selection.idx
    readonly property bool sounds: selection.sounds
    onPlayerChanged: {
        refresh()
        Qt.callLater(receive)
    }
    onSoundsChanged: refresh()

    property string title: ""
    property string artistName: ""
    property string art: ""
    property string previousTitle: ""
    property string previousArtist: ""
    property string previousArt: ""
    property int direction: 1
    property real fromValue: 0
    property real step: 1
    property real letter: 1
    readonly property real advance: Theme.reduceMotion ? 0 : 1
    function receive() {
        var j = player
        var t = j ? (j.trackTitle || I18n.t("mpris.no_title")) : ""
        var a = j ? (j.trackArtist || j.identity || "") : ""
        var u = j ? String(j.trackArtUrl || "") : ""

        var barely = swapAnimation.running && step < 0.5
        if (!barely && title !== "" && t !== "" && t !== title && panelVisible) {
            var x = step < 1 ? (fromValue + direction * 48) * (1 - step) : 0
            swapAnimation.stop()
            previousTitle = title
            previousArtist = artistName
            previousArt = art
            fromValue = x
            direction = Date.now() - ShellState.previousTrackAt < 1500 ? -1 : 1
            step = 0
            letter = 0
            swapAnimation.start()
        }
        title = t
        artistName = a
        art = u
    }
    Connections {
        target: card.player
        ignoreUnknownSignals: true
        function onTrackTitleChanged() { Qt.callLater(card.receive) }
        function onTrackArtistChanged() { Qt.callLater(card.receive) }
        function onTrackArtUrlChanged() { Qt.callLater(card.receive) }
    }
    Component.onCompleted: receive()
    ParallelAnimation {
        id: swapAnimation
        NumberAnimation { target: card; property: "step"; to: 1; duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        NumberAnimation { target: card; property: "letter"; to: 1; duration: Theme.durMedium }
    }
    function refresh() {
        if (player && player.positionSupported)
            player.positionChanged()
    }
    function formatTime(s) {
        s = Math.max(0, Math.floor(s || 0))
        var m = Math.floor(s / 60)
        var r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    Timer {
        interval: 1000
        repeat: true
        running: card.visible && card.sounds && card.panelVisible
        triggeredOnStart: true
        onTriggered: card.refresh()
    }
    onPanelVisibleChanged: if (panelVisible) refresh()

    Divider { above: 6; below: 8 }

    Item {
        visible: card.total > 1
        width: parent.width
        height: visible ? 24 : 0
        Label {
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 88
            kindName: "eyebrow"
            text: card.player ? (card.player.identity || I18n.t("mpris.mediaplayer")) : ""
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Selector1 {
                kindGlyph: "chevronLeft"
                label: I18n.t("mpris.mediaplayer_previous")
                onPressed: {
                    ShellState.goingBack()
                    selection.move(-1)
                }
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                kindName: "meta"
                mono: true
                text: (card.idx + 1) + "/" + card.total
            }
            Selector1 { kindGlyph: "chevronRight"; label: I18n.t("mpris.mediaplayer_next"); onPressed: selection.move(1) }
        }
    }

    Item {
        width: parent.width
        height: 52

        ClippingRectangle {
            id: cover
            x: 2
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            height: 48
            radius: 10
            color: Theme.accentSoft
            border.width: 1
            border.color: Theme.divider

            Item {
                width: parent.width
                height: parent.height
                visible: card.step < 1
                x: card.advance * (card.fromValue + (-48 * card.direction - card.fromValue) * card.step)
                opacity: 1 - (card.advance ? 0.6 : 1) * card.step
                Image {
                    anchors.fill: parent
                    source: card.previousArt
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }
            }

            Item {
                width: parent.width
                height: parent.height
                x: card.step < 1 ? card.advance * (card.fromValue + 48 * card.direction) * (1 - card.step) : 0
                opacity: card.advance ? 1 : card.step
                Image {
                    id: picture
                    anchors.fill: parent
                    source: card.art
                    sourceSize: Qt.size(96, 96)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    visible: status === Image.Ready
                }

                Shape {
                    visible: picture.status !== Image.Ready
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Theme.link
                        strokeWidth: 2
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        PathSvg {
                            path: "M9 18 L9 5 L21 3 L21 16 M3 18 A3 3 0 1 0 9 18 A3 3 0 1 0 3 18 M15 16 A3 3 0 1 0 21 16 A3 3 0 1 0 15 16"
                        }
                    }
                }
            }
        }

        Item {
            x: 62
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 62 - 30
            height: nowTime.implicitHeight
            clip: card.letter < 1
            readonly property real closesNow: Math.min(1, card.letter * Theme.durMedium / Theme.durTap)
            readonly property real enterProgress: Math.max(0, Math.min(1, (card.letter * Theme.durMedium - 80) / 160))
            id: texts
            Caption {
                visible: texts.closesNow < 1
                x: -16 * card.direction * card.advance * texts.closesNow
                opacity: 1 - texts.closesNow
                title: card.previousTitle
                artistName: card.previousArtist
                Accessible.ignored: true
            }
            Caption {
                id: nowTime
                x: 16 * card.direction * card.advance * (1 - texts.enterProgress)
                opacity: texts.enterProgress
                title: card.title
                artistName: card.artistName
            }
        }

        RippleMpris {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            isActive: card.sounds && card.panelVisible && !Theme.reduceMotion
        }
    }

    Item {
        id: progress
        readonly property var j: card.player
        readonly property bool hasDuration: j !== null && j.lengthSupported && j.length > 0
        visible: hasDuration
        width: parent.width
        height: hasDuration ? 30 : 0
        readonly property real ratio: hasDuration ? Math.max(0, Math.min(1, j.position / j.length)) : 0
        readonly property bool skippable: hasDuration && j.canSeek && j.positionSupported
        function jumpSeconds(d) {
            if (skippable)
                j.position = Math.max(0, Math.min(j.length, j.position + d))
        }
        activeFocusOnTab: skippable
        Keys.onLeftPressed: jumpSeconds(-5)
        Keys.onRightPressed: jumpSeconds(5)
        Accessible.role: Accessible.Slider
        Accessible.name: I18n.t("mpris.pos")
        Accessible.description: I18n.t("mpris.of", { a: card.formatTime(hasDuration ? j.position : 0), b: card.formatTime(hasDuration ? j.length : 0) })
        Accessible.focusable: skippable
        Accessible.onIncreaseAction: jumpSeconds(5)
        Accessible.onDecreaseAction: jumpSeconds(-5)

        Rectangle {
            id: lane
            x: 2
            y: 8
            width: parent.width - 4
            height: 4
            radius: 2
            color: Theme.tooltip
            FocusRing {
                display: progress.activeFocus
                cornerRadius: 2
                slack: 5
            }
            Rectangle {
                width: parent.width * progress.ratio
                height: parent.height
                radius: 2
                color: Theme.link
            }
            Rectangle {
                visible: progress.j && progress.j.canSeek && (zone.containsMouse || zone.pressed)
                x: parent.width * progress.ratio - width / 2
                anchors.verticalCenter: parent.verticalCenter
                width: 10
                height: 10
                radius: 5
                color: Theme.link
            }
        }
        MouseArea {
            id: zone
            x: 0
            y: 0
            width: parent.width
            height: 20
            hoverEnabled: true
            preventStealing: true
            enabled: progress.hasDuration && progress.j.canSeek && progress.j.positionSupported
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            function jump(mx) {
                var r = Math.max(0, Math.min(1, (mx - lane.x) / lane.width))
                progress.j.position = r * progress.j.length
            }
            onPressed: mouse => jump(mouse.x)
            onPositionChanged: mouse => { if (pressed) jump(mouse.x) }
        }
        Label {
            x: 2
            y: 15
            kindName: "meta"
            mono: true
            text: card.formatTime(progress.hasDuration ? progress.j.position : 0)
        }
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 2
            y: 15
            kindName: "meta"
            mono: true
            text: card.formatTime(progress.hasDuration ? progress.j.length : 0)
        }
    }

    Item {
        width: parent.width
        height: 44
        Row {
            anchors.centerIn: parent
            spacing: 14
            ButtonTransport {
                kindName: "previous"
                label: I18n.t("mpris.previous")
                isActive: card.player ? card.player.canGoPrevious : false
                onPressed: {
                    ShellState.goingBack()
                    card.player.previous()
                }
            }
            ButtonTransport {
                kindName: "play"
                label: card.sounds ? I18n.t("mpris.pause") : I18n.t("mpris.play")
                main: true
                sounds: card.sounds
                isActive: card.player ? card.player.canTogglePlaying : false
                onPressed: card.player.togglePlaying()
            }
            ButtonTransport {
                kindName: "next"
                label: I18n.t("mpris.next")
                isActive: card.player ? card.player.canGoNext : false
                onPressed: card.player.next()
            }
        }
    }

    component Caption: Column {
        property string title: ""
        property string artistName: ""
        width: parent ? parent.width : 0
        spacing: 2
        Label {
            width: parent.width
            text: parent.title
            font.pixelSize: Theme.letter(13)
            font.weight: Font.Bold
        }
        Label {
            width: parent.width
            kindName: "meta"
            text: parent.artistName
        }
    }

    component Selector1: Rectangle {
        id: sel1
        property string kindGlyph: "chevronRight"
        property string label: ""
        signal pressed
        function pushDown() {
            Sounds.playSound("toggle")
            pressed()
        }
        width: 24
        height: 24
        radius: 12
        color: ar.containsMouse || activeFocus ? Theme.hoverSoft : "transparent"
        activeFocusOnTab: true
        Keys.onReturnPressed: pushDown()
        Keys.onEnterPressed: pushDown()
        Keys.onSpacePressed: pushDown()
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.focusable: true
        Accessible.onPressAction: pushDown()
        FocusRing {
            display: sel1.activeFocus
            cornerRadius: sel1.radius
        }
        IcoGlyph {
            anchors.centerIn: parent
            kindName: sel1.kindGlyph
            width: 11
            height: 11
            thickness: 2.3
            color: Theme.link
        }
        MouseArea {
            id: ar
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: Sounds.playSound("hover")
            onClicked: sel1.pushDown()
        }
    }
}
