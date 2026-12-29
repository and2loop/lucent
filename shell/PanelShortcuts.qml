// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell

Popup {
    id: win

    keyName: "shortcuts"
    fastKeyboard: true
    spaceNames: "quickshell-shortcuts"
    blurRadius: Theme.panelRadius
    blurTarget: glass

    readonly property int boxWidth: 600
    readonly property int padding: 16
    readonly property int rowHeight: 30
    readonly property int sectionHeight: 28

    property string request: ""
    function normalize(t) {
        var s = String(t || "").toLowerCase()
        try {
            s = s.normalize("NFD").replace(/[̀-ͯ]/g, "")
        } catch (e) {
        }
        return s
    }
    readonly property var results: {
        var words = normalize(request).split(/\s+/).filter(p => p !== "")
        var everything = Shortcuts.items
        if (words.length === 0)
            return everything
        var outside = []
        for (var i = 0; i < everything.length; i++) {
            var haystack = normalize(everything[i].heading + " " + everything[i].combo + " " + everything[i].category + " " + everything[i].keywords)
            var ok = true
            for (var k = 0; k < words.length && ok; k++)
                ok = haystack.indexOf(words[k]) >= 0
            if (ok)
                outside.push(everything[i])
        }
        return outside
    }

    function restore() {
        field.text = ""
        items.positionViewAtBeginning()
        field.forceActiveFocus()
    }
    onAboutToOpen: restore()
    Connections {
        target: ShellState
        function onShortcutsRequestsChanged() {
            win.restore()
        }
    }

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: win.boxWidth
        x: Math.round((win.width - width) / 2)
        y: Math.round(win.height * 0.10) - (1 - win.appearance) * Theme.shiftKeyboard
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.Top
        scale: 1
        height: content.implicitHeight + 12 + 14
        Behavior on height {
            enabled: win.motion && win.appearance >= 1
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: field.forceActiveFocus()
        }

        Column {
            id: content
            x: win.padding
            y: 12
            width: parent.width - 2 * win.padding

            Item {
                width: parent.width
                height: 40

                Item {
                    id: magnifier
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    Rectangle {
                        width: 13
                        height: 13
                        radius: 6.5
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.dimmed
                    }
                    Rectangle {
                        x: 11
                        y: 10
                        width: 2.2
                        height: 7.5
                        radius: 1.1
                        rotation: -45
                        transformOrigin: Item.Top
                        color: Theme.dimmed
                    }
                }
                TextInput {
                    id: field
                    anchors.left: magnifier.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    color: Theme.text
                    selectionColor: Theme.aeroBlue
                    selectedTextColor: Theme.textOnAccent
                    selectByMouse: true
                    clip: true
                    font.family: Paths.fontName
                    font.pixelSize: Theme.heroSize
                    font.weight: Font.DemiBold
                    onTextChanged: {
                        win.request = text
                        items.positionViewAtBeginning()
                    }

                    Keys.onPressed: ev => {
                        var step = win.rowHeight * 3
                        if (ev.key === Qt.Key_Escape)
                            ShellState.closeShortcuts()
                        else if (ev.key === Qt.Key_Down)
                            items.contentY = Math.min(Math.max(0, items.contentHeight - items.height), items.contentY + step)
                        else if (ev.key === Qt.Key_Up)
                            items.contentY = Math.max(0, items.contentY - step)
                        else if (ev.key === Qt.Key_PageDown)
                            items.contentY = Math.min(Math.max(0, items.contentHeight - items.height), items.contentY + items.height * 0.9)
                        else if (ev.key === Qt.Key_PageUp)
                            items.contentY = Math.max(0, items.contentY - items.height * 0.9)
                        else
                            return
                        ev.accepted = true
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        visible: field.text === ""
                        color: Theme.dimmed
                        font.pixelSize: Theme.heroSize
                        font.weight: Font.Normal
                        text: I18n.t("action.search")
                    }
                }
            }
            Divider { above: 4; below: 6 }

            Label {
                visible: win.results.length === 0
                x: 9
                height: win.rowHeight + 6
                verticalAlignment: Text.AlignVCenter
                width: parent.width - 18
                kindName: "meta"
                text: Shortcuts.items.length === 0 ? I18n.t("shortcuts.no_read") : I18n.t("sp.no_shortcuts")
            }

            ListView {
                id: items
                visible: win.results.length > 0
                width: parent.width
                height: visible ? Math.min(contentHeight, Math.max(220, win.height * 0.66)) : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Elastic { id: listElastic; view: items }
                model: win.results
                section.property: "category"
                section.criteria: ViewSection.FullString
                section.delegate: Item {
                    required property string section
                    width: items.width
                    height: win.sectionHeight
                    Label {
                        x: 9
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        kindName: "eyebrow"
                        text: section
                    }
                }

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: items.width
                    height: win.rowHeight
                    radius: Theme.capsule(height)
                    color: zone.containsMouse ? Theme.hoverSoft : "transparent"

                    Label {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, keycaps.x - x - 10)
                        text: row.modelData.heading
                    }
                    Row {
                        id: keycaps
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Repeater {
                            model: row.modelData.combo.split("+")
                            KeycapGel {
                                required property string modelData
                                label: modelData
                            }
                        }
                    }
                    MouseArea {
                        id: zone
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }
                }
            }
        }
    }
}
