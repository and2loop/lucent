// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Item {
    id: card

    required property var item
    property bool chosen: false
    property real nowTime: 0
    readonly property string type: item.type || "text"
    readonly property bool wasPinned: item.wasPinned === true
    readonly property bool over: isHovered.hovered
    readonly property var names: ({ text: I18n.t("clip.text"), link: I18n.t("clip.link"), code: I18n.t("clip.code"), picture: I18n.t("clip.picture"), file: I18n.t("clip.file"), color: I18n.t("clip.color") })

    signal pressed
    signal toggleFixed
    signal removeRequested
    signal pointer(real x, real y)

    width: 172
    height: 156
    Accessible.role: Accessible.ListItem
    Accessible.name: (names[type] || I18n.t("clip.text")) + ": " + String(item.view).slice(0, 120)
    Accessible.description: (wasPinned ? I18n.t("clip.pinned_note") : "") + I18n.t("clip.enter")
    Accessible.selected: chosen
    Accessible.onPressAction: card.pressed()

    HoverHandler {
        id: isHovered
    }

    function thousands(n) {
        return Number(n).toLocaleString(Qt.locale(I18n.language === "es" ? "es_ES" : "en_GB"), "f", 0)
    }
    function age() {
        var m = Math.max(0, (nowTime - (item.t || nowTime)) / 60)
        if (m < 1)
            return I18n.t("clip.now")
        if (m < 60)
            return Math.floor(m) + " min"
        if (m < 1440)
            return Math.floor(m / 60) + " h"
        if (m < 2880)
            return I18n.t("clip.yesterday")
        return Math.floor(m / 1440) + " d"
    }
    function domain(u) {
        var s = String(u).trim()
        var m = s.match(/^[a-z]+:\/\/(?:[^\/?#@]*@)?([^\/?#]+)/i)
        if (!m)
            m = s.match(/^mailto:(.+)$/i) || s.match(/^([^\/?#]+)/)
        return m ? m[1].replace(/^www\./i, "") : s
    }
    function filesIn(text) {
        var out = []
        var lines = String(text || "").split(/\r?\n/)
        for (var i = 0; i < lines.length; i++) {
            var l = lines[i].trim()
            if (l === "" || l.charAt(0) === "#")
                continue
            if (l.indexOf("file://") === 0) {
                var r = l.slice(7)
                if (r.indexOf("localhost/") === 0)
                    r = r.slice(9)
                try {
                    r = decodeURIComponent(r)
                } catch (e) {
                }
                out.push(r)
            }
        }
        return out
    }
    function shortFolder(path) {
        var i = path.lastIndexOf("/")
        var d = i > 0 ? path.slice(0, i) : (i === 0 ? "/" : "")
        var home = String(Quickshell.env("HOME") || "")
        if (home !== "" && d === home)
            return "~"
        if (home !== "" && d.indexOf(home + "/") === 0)
            return "~" + d.slice(home.length)
        return d
    }

    function colorOf(text) {
        var s = String(text).trim().toLowerCase()
        var h = s.match(/^#([0-9a-f]+)$/)
        if (h) {
            var x = h[1].length === 3 ? h[1].replace(/./g, "$&$&") : h[1]
            var v = i => parseInt(x.substr(i, 2), 16) / 255
            return Qt.rgba(v(0), v(2), v(4), x.length === 8 ? v(6) : 1)
        }
        var f = s.match(/^(rgb|hsl)a?\(([^)]*)\)$/)
        if (!f)
            return Qt.rgba(0, 0, 0, 0)
        var n = f[2].split(/[\s,\/]+/).filter(p => p !== "")
        var num = (p, ratio) => String(p).indexOf("%") >= 0 ? parseFloat(p) / 100 : parseFloat(p) / ratio
        var a = n.length > 3 ? num(n[3], 1) : 1
        if (f[1] === "rgb")
            return Qt.rgba(num(n[0], 255), num(n[1], 255), num(n[2], 255), a)
        return Qt.hsla((parseFloat(n[0]) % 360) / 360, num(n[1], 100), num(n[2], 100), a)
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: Qt.alpha(Theme.onToday, Theme.night ? 0.45 : 0.62)
    }
    Rectangle {
        anchors.fill: parent
        radius: Theme.cardRadius
        color: card.chosen ? Theme.accentSoft : (card.over ? Theme.hoverSoft : "transparent")
        border.width: 1
        border.color: card.chosen ? Theme.indicator : (card.over ? Theme.glassEdge : Theme.tileBorder)
        Behavior on color {
            enabled: !Theme.reduceMotion
            ColorAnimation { duration: 100 }
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.pressed()
        onPositionChanged: ev => {
            var p = mapToItem(null, ev.x, ev.y)
            card.pointer(p.x, p.y)
        }
    }

    Row {
        x: 10
        y: 8
        height: 18
        spacing: 6
        IcoKind {
            anchors.verticalCenter: parent.verticalCenter
            kindName: card.type
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Theme.letter(12)
            font.weight: Font.Bold
            color: Theme.link
            text: card.names[card.type] || I18n.t("clip.text")
        }
    }
    Label {
        visible: !actionList.visible
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: 8
        height: 18
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Theme.letter(12)
        color: Theme.dimmed
        text: card.wasPinned ? "" : card.age()
    }
    Row {
        id: actionList
        visible: card.over
        anchors.right: parent.right
        anchors.rightMargin: 5
        y: 5
        spacing: 2
        ButtonMini {
            visible: card.item.kindName === "text"
            glyph: "pin"
            activeFocusOnTab: false
            tip: card.wasPinned ? I18n.t("clip.drop_pinned") : I18n.t("clip.pin")
            onPressed: card.toggleFixed()
        }
        ButtonMini {

            visible: !card.wasPinned
            glyph: "close"
            danger: true
            activeFocusOnTab: false
            tip: I18n.t("clip.remove")
            onPressed: card.removeRequested()
        }
    }

    Label {
        visible: card.type === "text"
        x: 10
        y: 30
        width: parent.width - 20
        height: 96
        clip: true
        wrapMode: Text.Wrap
        maximumLineCount: 5
        font.pixelSize: Theme.letter(13)
        font.weight: Font.Normal
        lineHeight: 18
        lineHeightMode: Text.FixedHeight
        text: card.type === "text" ? card.item.view : ""
    }

    Column {
        visible: card.type === "file"
        x: 10
        y: 30
        width: parent.width - 20
        spacing: 2
        readonly property var paths: card.type === "file" ? card.filesIn(card.item.text) : []
        readonly property string first: paths.length > 0 ? paths[0] : ""
        Label {
            width: parent.width
            font.weight: Font.Bold
            elide: Text.ElideMiddle
            text: {
                if (parent.first === "")
                    return ""
                var i = parent.first.lastIndexOf("/")
                return i >= 0 ? parent.first.slice(i + 1) : parent.first
            }
        }
        Label {
            width: parent.width
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 3
            font.pixelSize: Theme.letter(12)
            font.weight: Font.Normal
            lineHeight: 17
            lineHeightMode: Text.FixedHeight
            color: Theme.dimmed
            text: parent.first !== "" ? card.shortFolder(parent.first) : ""
        }
    }

    Column {
        visible: card.type === "link"
        x: 10
        y: 30
        width: parent.width - 20
        spacing: 2
        Label {
            width: parent.width
            font.weight: Font.Bold
            text: card.type === "link" ? card.domain(card.item.text) : ""
        }
        Label {
            width: parent.width
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 4
            font.pixelSize: Theme.letter(12)
            font.weight: Font.Normal
            lineHeight: 17
            lineHeightMode: Text.FixedHeight
            color: Theme.dimmed
            text: card.type === "link" ? card.item.view : ""
        }
    }

    Item {
        visible: card.type === "code"
        x: 10
        y: 30
        width: parent.width - 20
        height: 96
        clip: true
        Label {

            width: parent.width
            wrapMode: card.item.lines === 1 ? Text.WrapAnywhere : Text.NoWrap
            maximumLineCount: 6
            mono: true
            elide: Text.ElideNone
            font.pixelSize: Theme.letter(12)
            font.weight: Font.Normal
            lineHeight: 16
            lineHeightMode: Text.FixedHeight
            text: card.type === "code" ? String(card.item.text).split("\n").slice(0, 6).join("\n") : ""
        }
    }

    Rectangle {
        visible: card.type === "color"
        x: 10
        y: 30
        width: parent.width - 20
        height: 96
        radius: 10
        color: card.type === "color" ? card.colorOf(card.item.text) : "transparent"
        border.width: 1
        border.color: Theme.controlBorder
    }

    Item {
        id: frame
        visible: card.type === "picture"
        x: 8
        y: 30
        width: parent.width - 16
        height: 98

        Canvas {
            id: checker
            anchors.fill: parent
            visible: card.type === "picture"
            readonly property color ink: Theme.tooltip
            onInkChanged: requestPaint()
            onPaint: {
                var c = getContext("2d")
                c.reset()
                c.beginPath()
                c.roundedRect(0, 0, width, height, 8, 8)
                c.clip()
                c.fillStyle = ink
                for (var f = 0; f * 8 < height; f++)
                    for (var k = f % 2; k * 8 < width; k += 2)
                        c.fillRect(k * 8, f * 8, 8, 8)
            }
        }

        Image {
            id: thumbnail
            readonly property real widthReal: card.item.boxWidth || implicitWidth
            readonly property real heightReal: card.item.boxHeight || implicitHeight
            readonly property real ratio: widthReal > 0 && heightReal > 0 ? Math.min(1, frame.width / widthReal, frame.height / heightReal) : 1
            anchors.centerIn: parent
            width: Math.max(2, Math.round(widthReal * ratio))
            height: Math.max(2, Math.round(heightReal * ratio))
            source: card.type === "picture" && card.item.thumbnailPath ? "file://" + card.item.thumbnailPath : ""
            asynchronous: true
            cache: false
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 340
            sourceSize.height: 340
        }
        IcoKind {
            anchors.centerIn: parent
            visible: card.type === "picture" && thumbnail.status !== Image.Ready
            width: 32
            height: 32
            kindName: "picture"
            color: Theme.dimmed
        }
    }

    Label {
        x: 10
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 7
        width: parent.width - 20 - (card.wasPinned ? 20 : 0)
        height: 17
        verticalAlignment: Text.AlignVCenter
        mono: card.type === "color"
        font.pixelSize: Theme.letter(12)
        font.weight: Font.Normal
        color: Theme.dimmed
        text: {
            var it = card.item
            switch (card.type) {
            case "picture":
                return it.format + (it.boxWidth > 0 ? " · " + card.thousands(it.boxWidth) + " × " + card.thousands(it.boxHeight) : "") + " · " + it.sizeText
            case "color":
                return String(it.text).trim()
            case "code":
                return it.lines === 1 ? I18n.t("clip.one_line") : I18n.t("clip.lines", { n: card.thousands(it.lines) })
            case "file":
                var fileCount = card.filesIn(it.text).length
                return fileCount > 1 ? I18n.t("clip.n_files", { n: fileCount }) : ""
            default:
                return ""
            }
        }
    }
    IcoGlyph {
        visible: card.wasPinned
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        width: 14
        height: 14
        kindName: "pin"
        color: Theme.link
    }
}
