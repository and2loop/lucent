// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick

Popup {
    id: win

    keyName: "displays"
    spaceNames: "quickshell-displays"
    blurRadius: Theme.panelRadius
    blurTarget: glass

    readonly property int boxWidth: 340
    readonly property int padding: 14
    readonly property bool confirming: Displays.pending
    readonly property bool hasExternal: Displays.external.length > 0
    property int remain: 0

    readonly property var options: [
        { mode: "laptop", label: I18n.t("screen.laptop"), asksLid: true },
        { mode: "mirror", label: I18n.t("screen.mirror"), asksLid: true },
        { mode: "extend", label: I18n.t("screen.extend"), asksLid: false },
        { mode: "external", label: I18n.t("screen.external"), asksLid: false }
    ]
    readonly property var sides: ["left", "above", "right"]
    readonly property var scales: [1, 1.25, 1.5, 2]

    function choose(mode) {
        Sounds.playSound("dock_click")
        ShellState.closeScreens(true)

        if (mode !== Displays.mode || mode === "extend")
            Displays.choose(mode)
    }
    function keep() {
        Sounds.playSound("toggle")
        Displays.confirm()
        ShellState.closeScreens(true)
    }
    function goBack() {
        Displays.revert()
        ShellState.closeScreens(true)
    }
    function focusInitial() {
        if (confirming) {
            returnButton.forceActiveFocus()
            return
        }
        for (var i = 0; i < rows.count; i++) {
            var f = rows.itemAt(i) as Option
            if (f && f.current && f.isActive) {
                f.forceActiveFocus()
                return
            }
        }
        var first = rows.itemAt(2) as Option
        if (first)
            first.forceActiveFocus()
    }

    onAboutToOpen: {
        Displays.refresh()
        Qt.callLater(win.focusInitial)
    }

    onAboutToClose: {
        if (Displays.pending)
            Displays.revert()
    }
    onConfirmingChanged: Qt.callLater(win.focusInitial)
    onHasExternalChanged: Qt.callLater(win.focusInitial)

    Timer {
        interval: 250
        repeat: true
        triggeredOnStart: true
        running: win.confirming && win.isOpen
        onTriggered: win.remain = Math.max(0, Math.min(10, Math.floor(Displays.pendingUntil - Date.now() / 1000)))
    }

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: win.boxWidth
        height: bodyText.implicitHeight + 2 * win.padding
        x: win.width - width - 8
        y: 8 - (1 - win.appearance) * Theme.shiftPopup
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.TopRight
        scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.appearance))
        Accessible.role: Accessible.Pane
        Accessible.name: I18n.t("settings.projector")

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: bodyText
            x: win.padding
            y: win.padding
            width: parent.width - 2 * win.padding
            spacing: 6

            Row {
                spacing: 8
                height: 22
                IcoScreen {
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.link
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Theme.letter(15)
                    font.weight: Font.Bold
                    text: win.confirming ? I18n.t("screen.looks_good") : I18n.t("settings.projector")
                }
            }

            Column {
                visible: win.confirming
                width: parent.width
                spacing: 10
                Row {
                    anchors.right: parent.right
                    spacing: 8
                    ButtonPill {
                        id: returnButton
                        label: I18n.t("screen.revert", { n: win.remain + " s" })
                        KeyNavigation.right: keepButton
                        onPressed: win.goBack()
                    }
                    ButtonPill {
                        id: keepButton
                        label: I18n.t("screen.keep")
                        KeyNavigation.left: returnButton
                        onPressed: win.keep()
                    }
                }
            }

            Column {
                visible: !win.confirming
                width: parent.width
                spacing: 4

                Note {
                    visible: win.hasExternal
                    text: Displays.external.map(function (e) {
                        return e.displayName
                    }).join("\n")
                }
                Note {
                    visible: !win.hasExternal
                    font.pixelSize: Theme.letter(13)
                    text: !Displays.wasRead ? I18n.t("screen.searching")
                        : (!Displays.available ? I18n.t("screen.no_read")
                        : I18n.t("screen.none"))
                }

                Repeater {
                    id: rows
                    model: win.options

                    Option {
                        id: row
                        required property var modelData
                        required property int index
                        visible: win.hasExternal
                        width: parent.width
                        mode: modelData.mode
                        label: modelData.label
                        isActive: !(modelData.asksLid && Displays.lidClosed)
                        detailText: isActive ? "" : I18n.t("screen.lid")
                        current: Displays.mode === modelData.mode
                        KeyNavigation.up: row.index > 0 ? rows.itemAt(row.index - 1) : null
                        KeyNavigation.down: row.index < rows.count - 1 ? rows.itemAt(row.index + 1) : null
                        onChosen: win.choose(mode)
                    }
                }

                Column {
                    visible: win.hasExternal && Displays.mode === "extend"
                    width: parent.width
                    spacing: 4
                    Divider {
                        above: 4
                        below: 2
                    }
                    Note {
                        text: I18n.t("mpris.pos")
                    }
                    Selector {
                        label: I18n.t("screen.pos")
                        options: [I18n.t("screen.left"), I18n.t("screen.above"), I18n.t("screen.right")]
                        current: win.sides.indexOf(Displays.side)
                        onChoose: i => Displays.order(["pos", win.sides[i]])
                    }
                    Note {
                        text: I18n.t("screen.size")
                    }
                    Selector {
                        label: I18n.t("screen.scale")
                        options: ["100 %", "125 %", "150 %", "200 %"]
                        current: win.hasExternal ? win.scales.indexOf(Displays.external[0].scale) : -1
                        onChoose: i => Displays.order(["scale", String(win.scales[i])])
                    }
                }

                Divider {
                    visible: win.hasExternal
                    above: 4
                    below: 2
                }
                Note {
                    visible: win.hasExternal
                    text: I18n.t("screen.no_image")
                }
            }
        }
    }

    component Note: Label {
        width: parent ? parent.width : 0
        kindName: "meta"
        color: Theme.text
        font.pixelSize: Theme.letter(12)
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
    }

    component Option: Rectangle {
        id: op
        property string mode: ""
        property string label: ""
        property string detailText: ""
        property bool current: false
        property bool isActive: true
        signal chosen

        function enable() {
            if (isActive)
                chosen()
        }
        height: 40
        radius: Theme.cardRadius
        color: zone.pressed && isActive ? Theme.pressed
            : (current ? Theme.accentSoft : ((zone.containsMouse && isActive) || activeFocus ? Theme.hoverSoft : "transparent"))
        activeFocusOnTab: true
        Keys.onReturnPressed: op.enable()
        Keys.onEnterPressed: op.enable()
        Keys.onSpacePressed: op.enable()
        Accessible.role: Accessible.RadioButton
        Accessible.name: label
        Accessible.description: detailText
        Accessible.checkable: true
        Accessible.checked: current
        Accessible.focusable: true
        Accessible.onPressAction: op.enable()

        IcoScreens {
            id: drawing
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            mode: op.mode
            opacity: op.isActive ? 1 : 0.45
        }
        Column {
            anchors.left: drawing.right
            anchors.leftMargin: 12
            anchors.right: mark.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Label {
                width: parent.width
                text: op.label
                color: op.isActive ? Theme.text : Theme.dimmed
            }
            Label {
                width: parent.width
                kindName: "meta"
                font.pixelSize: Theme.letter(12)
                color: op.isActive ? Theme.text : Theme.dimmed
                visible: text !== ""
                text: op.detailText
            }
        }
        Rectangle {
            id: mark
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.indicator
            opacity: op.current ? 1 : 0
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: op.isActive ? Qt.PointingHandCursor : Qt.ArrowCursor
            onEntered: Sounds.playSound("hover")
            onClicked: op.enable()
        }
        FocusRing {
            display: op.activeFocus
            cornerRadius: op.radius
            slack: 0
        }
    }
}
