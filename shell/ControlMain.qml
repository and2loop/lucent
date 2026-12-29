// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Bluetooth

Column {
    id: view

    width: parent ? parent.width : 0
    spacing: 10
    Component.onCompleted: {
        ShellState.readBrightness()
        ShellState.readNetwork()
        ShellState.applyLimit()
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var connected: Bluetooth.devices.values.filter(d => d.connected).map(d => d.name)

    Grid {
        columns: 2
        spacing: 8
        readonly property real boxWidth: (view.width - spacing) / 2

        Mosaic {
            width: parent.boxWidth
            glyph: "wifi"
            heading: I18n.t("cc.wifi")
            detailText: !ShellState.wifi ? I18n.t("status.off")
                : (ShellState.ssid !== "" ? ShellState.ssid : I18n.t("cc.no_connection"))
            isActive: ShellState.wifi
            subview: I18n.t("cc.networks")
            onPressed: ShellState.network.setWifi(!ShellState.wifi)
            onShowDetail: ShellState.subview = "wifi"
        }
        Mosaic {
            width: parent.boxWidth
            glyph: "bluetooth"
            heading: I18n.t("cc.bluetooth")
            available: view.adapter !== null
            isActive: view.adapter !== null && view.adapter.enabled
            detailText: view.adapter === null ? I18n.t("status.unavailable")
                : (!view.adapter.enabled ? I18n.t("status.off")
                : (view.connected.length > 0 ? view.connected.join(", ") : I18n.t("status.on")))
            subview: view.adapter !== null ? I18n.t("cc.devices") : ""
            onPressed: ShellState.network.setBluetooth(!view.adapter.enabled)
            onShowDetail: ShellState.subview = "bluetooth"
        }
        Mosaic {
            width: parent.boxWidth
            glyph: "doNotDisturb"
            heading: I18n.t("cc.do_not_disturb")
            tone: Theme.amethyst
            isActive: ShellState.doNotDisturb
            detailText: I18n.t(isActive ? "status.on" : "status.off")
            onPressed: ShellState.setDoNotDisturb(!ShellState.doNotDisturb)
        }
        Mosaic {
            width: parent.boxWidth
            glyph: "awake"
            heading: I18n.t("cc.lid")
            tone: Theme.sunAmber
            isActive: ShellState.lidMode
            detailText: I18n.t(isActive ? "status.on" : "status.off")
            onPressed: ShellState.lidMode = !ShellState.lidMode
        }
    }

    Column {
        width: parent.width
        spacing: 4

        Item {
            visible: ShellState.brightness >= 0
            width: parent.width
            height: 30
            IcoGlyph {
                x: 6
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                kindName: "sun"
                thickness: 1.9
            }
            Slider {
                x: 34
                width: parent.width - x
                compact: true
                label: I18n.t("cc.brightness")
                paddingColor: Theme.sunAmber
                fromValue: 5
                val: Math.max(5, ShellState.brightness)
                onMove: v => ShellState.setBrightness(v)
                onRelease: v => ShellState.setBrightness(v)
            }
        }
        Item {
            width: parent.width
            height: 30
            ButtonRound {
                anchors.verticalCenter: parent.verticalCenter
                label: I18n.t(ShellState.muted ? "cc.unmute" : "cc.mute")
                onPressed: ShellState.toggleMute()
                IcoAudio {
                    volume: Math.max(0, ShellState.volume)
                    mute: ShellState.muted || ShellState.volume < 0
                }
            }
            Slider {
                x: 34
                width: parent.width - x - 34
                compact: true
                label: I18n.t("cc.volume")
                val: Math.max(0, ShellState.volume)
                opacity: ShellState.muted ? 0.6 : 1
                onMove: v => ShellState.setVolume(v / 100)
                onRelease: v => ShellState.setVolume(v / 100)
            }
            ButtonRound {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                kindName: "chevronRight"
                label: I18n.t("cc.outputs")
                onPressed: ShellState.subview = "audio"
            }
        }
    }

    Column {
        visible: ShellState.batteryPresent
        width: parent.width
        spacing: 6

        Item {
            width: parent.width
            height: 18
            Label {
                id: charge
                x: 2
                text: ShellState.batteryInfo >= 0 ? I18n.t("energy.battery", { n: ShellState.batteryInfo }) : ""
                font.weight: Font.Bold
            }
            Label {
                anchors.right: parent.right
                anchors.rightMargin: 2
                anchors.baseline: charge.baseline
                width: Math.min(implicitWidth, parent.width - charge.width - 14)
                kindName: "meta"
                text: ShellState.batteryTimeRemaining
            }
        }
        Selector {
            readonly property var keywords: ShellState.hasPerformance ? ["power-saver", "balanced", "performance"]
                : ["power-saver", "balanced"]
            visible: ShellState.profilesAvailable
            label: I18n.t("energy.profile")
            options: ShellState.hasPerformance
                ? [I18n.t("energy.saving"), I18n.t("energy.balanced"), I18n.t("energy.performance")]
                : [I18n.t("energy.saving"), I18n.t("energy.balanced")]
            current: keywords.indexOf(ShellState.profileName)
            onChoose: i => ShellState.setProfile(keywords[i])
        }
    }

    Item {
        width: parent.width
        height: 30

        ButtonFooter {
            label: I18n.t("cc.settings")
            onPressed: {
                Sounds.playSound("dock_click")
                ShellState.openSettings("")
            }
            Image {
                width: 18
                height: 18
                sourceSize: Qt.size(36, 36)
                source: "file://" + Paths.iconSettings
                asynchronous: true
            }
        }
        ButtonFooter {
            anchors.right: parent.right

            label: I18n.t(Theme.night ? "cc.day" : "cc.night")
            onPressed: ShellState.setMode(Theme.night ? "day" : "night")
            IcoGlyph {
                width: 15
                height: 15
                kindName: Theme.night ? "sun" : "moon"
                thickness: 1.9
            }
        }
    }

    component ButtonFooter: Rectangle {
        id: footer
        property string label: ""
        default property alias iconName: gap.data
        signal pressed

        width: row.width + 26
        height: 30
        radius: height / 2
        color: zone.containsMouse || activeFocus ? Theme.tilePaneHovered : Theme.tilePane
        border.width: 1
        border.color: Theme.tileBorder
        activeFocusOnTab: true
        Keys.onReturnPressed: footer.pressed()
        Keys.onEnterPressed: footer.pressed()
        Keys.onSpacePressed: footer.pressed()
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.focusable: true
        Accessible.onPressAction: footer.pressed()
        scale: zone.pressed && !Theme.reduceMotion ? 0.94 : 1
        Behavior on scale {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Item {
                id: gap
                anchors.verticalCenter: parent.verticalCenter
                width: childrenRect.width
                height: childrenRect.height
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: footer.label
            }
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: footer.pressed()
        }
        FocusRing {
            display: footer.activeFocus
            cornerRadius: footer.radius
        }
    }
}
