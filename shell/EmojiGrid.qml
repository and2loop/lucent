// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Io

Column {
    id: root

    property string request: ""
    property var normalize: t => String(t)
    signal selected(string char)

    readonly property int columnList: 10
    readonly property int slotHeight: 40
    property var payload: null
    property var recent: []
    property int sel: 0
    property bool byKeyboard: false
    property point pointer: Qt.point(-1, -1)

    function nameOf(e) {
        return I18n.language === "es" ? e[1] : e[4]
    }

    readonly property var sections: {
        if (!payload)
            return []
        var everything = payload.emojis
        var words = normalize(request).split(/\s+/).filter(p => p !== "")
        if (words.length === 0) {
            var perChar = Object.create(null)
            for (var i = 0; i < everything.length; i++)
                perChar[everything[i][0]] = everything[i]
            var items = []
            var used = recent.map(c => typeof c === "string" ? perChar[c] : undefined).filter(e => e !== undefined)
            if (used.length > 0)
                items.push({ heading: I18n.t("emoji.recent"), items: used })
            var byGroup = payload.groups.map(g => ({ heading: I18n.phrase(g), items: [] }))
            for (var j = 0; j < everything.length; j++)
                byGroup[everything[j][3]].items.push(everything[j])
            return items.concat(byGroup)
        }
        var phrase = words.join(" ")
        var found = []
        for (var k = 0; k < everything.length; k++) {
            var keywords = " " + everything[k][2] + " "
            var dots = 0
            for (var p = 0; p < words.length && dots >= 0; p++) {
                if (keywords.indexOf(" " + words[p] + " ") >= 0)
                    dots += 20
                else if (keywords.indexOf(" " + words[p]) >= 0)
                    dots += 10
                else if (words[p].length >= 3 && keywords.indexOf(words[p]) >= 0)
                    dots += 1
                else
                    dots = -1
            }
            if (dots < 0)
                continue
            var label = normalize(nameOf(everything[k]))
            dots += label === phrase ? 200 : (label.indexOf(phrase) === 0 ? 100 : 0)
            found.push({ e: everything[k], dots: dots, order: k })
        }
        found.sort((a, b) => b.dots - a.dots || a.e[1].length - b.e[1].length || a.order - b.order)
        return [{ heading: "", items: found.map(h => h.e) }]
    }

    readonly property var lattice: {
        var flat = [], rows = [], rowOf = []
        for (var s = 0; s < sections.length; s++) {
            var items = sections[s].items
            if (items.length === 0)
                continue
            if (sections[s].heading !== "")
                rows.push({ heading: sections[s].heading, startMenu: -1, items: [] })
            for (var i = 0; i < items.length; i += columnList) {
                var batch = items.slice(i, i + columnList)
                rows.push({ heading: "", startMenu: flat.length, items: batch })
                for (var j = 0; j < batch.length; j++) {
                    flat.push(batch[j])
                    rowOf.push(rows.length - 1)
                }
            }
        }
        return { flat: flat, rows: rows, rowOf: rowOf }
    }
    readonly property var current: lattice.flat[sel] || null
    readonly property int total: lattice.flat.length

    onRequestChanged: {
        sel = 0
        byKeyboard = false
    }
    onSelChanged: reveal()

    function move(dx, dy) {
        if (total === 0)
            return
        byKeyboard = true
        if (dx !== 0) {
            sel = Math.max(0, Math.min(total - 1, sel + dx))
            return
        }
        var rows = lattice.rows
        var columnIndex = sel - rows[lattice.rowOf[sel]].startMenu
        for (var f = lattice.rowOf[sel] + dy; f >= 0 && f < rows.length; f += dy) {
            if (rows[f].startMenu >= 0) {
                sel = rows[f].startMenu + Math.min(columnIndex, rows[f].items.length - 1)
                return
            }
        }
    }
    function reveal() {
        var f = lattice.rowOf[sel]
        if (f === undefined)
            return
        if (f > 0 && lattice.rows[f - 1].startMenu < 0)
            items.positionViewAtIndex(f - 1, ListView.Contain)
        items.positionViewAtIndex(f, ListView.Contain)
    }
    function choose(i) {
        var e = lattice.flat[i]
        if (!e)
            return

        recentFile.setText(JSON.stringify([e[0]].concat(recent.filter(c => c !== e[0]))
            .slice(0, 2 * columnList)) + "\n")
        selected(e[0])
    }

    FileView {
        path: Paths.emojis
        onLoaded: {
            try {
                root.payload = JSON.parse(text())
            } catch (e) {
                console.warn("GridEmojis: unreadable emoji data")
            }
        }
    }
    FileView {
        id: recentFile
        path: Theme.dirName + "/emojis-recent"
        printErrors: false
        blockWrites: true
        onLoaded: {
            try {
                var r = JSON.parse(text())
                root.recent = Array.isArray(r) ? r.filter(c => typeof c === "string").slice(0, 2 * root.columnList) : []
            } catch (e) {
                root.recent = []
            }
        }
    }

    Label {
        visible: root.payload !== null && root.total === 0
        x: 9
        height: root.slotHeight
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Theme.letter(12)
        font.weight: Font.Normal
        text: I18n.t("emoji.none")
    }
    ListView {
        id: items
        width: parent.width
        height: Math.min(contentHeight, 6 * root.slotHeight + 22)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Elastic { id: listElastic; view: items }
        model: root.lattice.rows
        Accessible.role: Accessible.List
        Accessible.name: I18n.t("sp.emojis")

        delegate: Item {
            id: row
            required property var modelData
            width: items.width
            height: modelData.startMenu < 0 ? 22 : root.slotHeight

            Label {
                visible: row.modelData.startMenu < 0
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: Theme.letter(12)
                font.weight: Font.Bold
                text: row.modelData.heading
            }
            Row {

                x: Math.floor((items.width - root.columnList * Math.floor(items.width / root.columnList)) / 2)
                Repeater {
                    model: row.modelData.items

                    Rectangle {
                        id: slot
                        required property var modelData
                        required property int index
                        readonly property int pos: row.modelData.startMenu + index
                        readonly property bool chosen: root.sel === pos
                        width: Math.floor(items.width / root.columnList)
                        height: root.slotHeight
                        radius: 10
                        color: chosen ? Theme.accentSoft : (zone.containsMouse ? Theme.hoverSoft : "transparent")
                        border.width: chosen ? (root.byKeyboard ? 2 : 1) : 0
                        border.color: Theme.indicator
                        Accessible.role: Accessible.Button
                        Accessible.name: root.nameOf(slot.modelData)
                        Accessible.selected: slot.chosen
                        Accessible.onPressAction: root.choose(slot.pos)

                        Text {
                            anchors.centerIn: parent
                            text: slot.modelData[0]
                            textFormat: Text.PlainText
                            color: Theme.text
                            font.family: "Noto Color Emoji"
                            font.pixelSize: Theme.letter(22)
                        }
                        MouseArea {
                            id: zone
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onPositionChanged: ev => {
                                var p = zone.mapToItem(null, ev.x, ev.y)
                                if (root.pointer.x >= 0 && Math.abs(p.x - root.pointer.x) + Math.abs(p.y - root.pointer.y) >= 1) {
                                    root.byKeyboard = false
                                    root.sel = slot.pos
                                }
                                root.pointer = p
                            }
                            onClicked: root.choose(slot.pos)
                        }
                    }
                }
            }
        }
    }
    Divider { above: 4; below: 4; visible: root.current !== null }
    Item {
        width: parent.width
        height: 30
        visible: root.current !== null

        Text {
            id: sample
            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.current ? root.current[0] : ""
            textFormat: Text.PlainText
            color: Theme.text
            font.family: "Noto Color Emoji"
            font.pixelSize: Theme.letter(22)
        }
        Label {
            anchors.left: sample.right
            anchors.leftMargin: 10
            anchors.right: help.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.current ? root.nameOf(root.current) : ""
        }
        Label {
            id: help
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Theme.letter(12)
            font.weight: Font.Normal
            text: I18n.t("sp.enter_backup")
        }
    }
}
