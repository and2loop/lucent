// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Bluetooth
import Quickshell.Services.UPower

Column {
    id: view

    width: parent ? parent.width : 0
    spacing: 2
    readonly property var network: ShellState.network
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool isOn: adapter !== null && adapter.enabled

    readonly property var deviceList: Bluetooth.devices.values.filter(d => d.paired)
        .sort((a, b) => b.connected - a.connected).slice(0, 6)

    function batteryOf(d) {
        if (d.batteryAvailable)
            return Math.round(d.battery * 100)

        var keyName = d.address.toUpperCase().replace(/:/g, "_")
        var up = UPower.devices.values
        for (var j = 0; j < up.length; j++)
            if (up[j].ready && up[j].isPresent && String(up[j].nativePath).toUpperCase().replace(/:/g, "_").indexOf(keyName) >= 0)
                return Math.round(up[j].percentage * 100)
        return -1
    }

    HeaderSubview {
        heading: I18n.t("cc.bluetooth")
        Switch {
            label: I18n.t("cc.bluetooth")
            isActive: view.isOn
            isOccupied: view.network.btBusy
            enabled: view.adapter !== null
            onChange: v => view.network.setBluetooth(v)
        }
    }
    Label {
        visible: !view.isOn || view.deviceList.length === 0
        x: 9
        height: 28
        verticalAlignment: Text.AlignVCenter
        kindName: "meta"
        text: I18n.t(!view.isOn ? "bt.dimmed" : "bt.none")
    }
    Repeater {
        model: view.isOn ? view.deviceList : []
        ListRow {
            required property var modelData
            label: modelData.name
            isOn: modelData.connected
            batteryInfo: modelData.connected ? view.batteryOf(modelData) : -1
            meta: I18n.t(view.network.isOccupied === modelData.address
                ? (modelData.connected ? "bt.disconnecting" : "bt.connecting")
                : (modelData.connected ? "bt.disconnect" : "bt.connect"))
            metaColor: modelData.connected ? Theme.dimmed : Theme.link
            onPressed: view.network.toggleDevice(modelData.address, modelData.connected, modelData.name)
        }
    }
    NoticeNet {
        visible: view.network.noticeMsg !== "" && view.network.noticeIsBluetooth
        text: view.network.noticeMsg
    }

    ListRow {
        label: I18n.t("bt.pair")
        dot: false
        onPressed: {
            Sounds.playSound("dock_click")
            ShellState.close()
            Launcher.open([Paths.blueman], "", I18n.t("cc.bluetooth"))
        }
    }
}
