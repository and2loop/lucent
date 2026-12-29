// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets

Item {
    id: card

    required property var screenName

    PlayerMpris { id: selection }
    readonly property var player: selection.player
    readonly property bool hasTrack: player !== null && (player.isPlaying || player.trackTitle !== "")
    readonly property bool hidden: OptionLockscreen.conceal

    function oneLine(t) {
        return String(t || "").replace(/\s+/g, " ")
    }
    readonly property string title: !hasTrack ? ""
        : (hidden ? (selection.sounds ? I18n.t("mpris.playing") : I18n.t("mpris.paused")) : (oneLine(player.trackTitle) || I18n.t("mpris.no_title")))
    readonly property string artistName: !hasTrack || hidden ? "" : oneLine(player.trackArtist)
    readonly property string cover: {
        if (!hasTrack || hidden)
            return ""
        var u = String(player.trackArtUrl || "")
        return u.indexOf("file://") === 0 ? u : ""
    }

    width: 360
    height: 64
    visible: hasTrack && opacity > 0
    enabled: screenName.isActive && !screenName.ctx.exiting
    opacity: hasTrack ? screenName.entry * (screenName.isActive ? 1 : 0) : 0
    Behavior on opacity {
        enabled: card.screenName.motion
        NumberAnimation { duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Accessible.role: Accessible.Grouping
    Accessible.name: artistName !== "" ? title + " · " + artistName : title

    Glass {
        anchors.fill: parent
        cornerRadius: Theme.menuRadius
        elevation: 3
        revive: false
        shadowScale: 0.7
        alpha: Theme.menuOpacity
    }

    ClippingRectangle {
        id: art
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 11
        color: Theme.accentSoft

        Image {
            id: picture
            anchors.fill: parent
            source: card.cover
            sourceSize: Qt.size(88, 88)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: status === Image.Ready
        }

        Shape {
            visible: picture.status !== Image.Ready
            anchors.centerIn: parent
            width: 24
            height: 24
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.text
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

    Column {
        anchors.left: art.right
        anchors.leftMargin: 10
        anchors.right: controls.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label {
            width: parent.width
            text: card.title
            color: Theme.text
        }
        Label {
            width: parent.width
            visible: text !== ""
            kindName: "meta"
            font.pixelSize: Theme.letter(12)
            text: card.artistName
            color: Theme.dimmed
        }
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Transport {
            kindName: "previous"
            label: I18n.t("mpris.previous")
            isActive: card.player ? card.player.canGoPrevious : false
            onPressed: card.player.previous()
        }
        Transport {
            kindName: "play"
            label: selection.sounds ? I18n.t("mpris.pause") : I18n.t("mpris.play")
            main: true
            sounds: selection.sounds
            isActive: card.player ? card.player.canTogglePlaying : false
            onPressed: card.player.togglePlaying()
        }
        Transport {
            kindName: "next"
            label: I18n.t("mpris.next")
            isActive: card.player ? card.player.canGoNext : false
            onPressed: card.player.next()
        }
    }

    component Transport: ButtonTransport {
        anchors.verticalCenter: parent.verticalCenter
        byKeyboard: false
        hasSound: false
        flatInk: Theme.text
        onPressed: card.screenName.ctx.activity()
    }
}
