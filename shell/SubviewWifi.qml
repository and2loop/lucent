// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Column {
    id: view

    width: parent ? parent.width : 0
    spacing: 2
    readonly property var network: ShellState.network

    Component.onCompleted: network.openNetworks()
    Component.onDestruction: network.forgetKey()

    Timer {
        interval: 8000
        running: true
        repeat: true
        onTriggered: view.network.loadNetworks("no")
    }

    HeaderSubview {
        heading: I18n.t("cc.wifi")
        Switch {
            label: I18n.t("cc.wifi")
            isActive: ShellState.wifi
            isOccupied: view.network.wifiBusy
            onChange: v => view.network.setWifi(v)
        }
    }
    Label {
        visible: !ShellState.wifi || !view.network.networksLoaded || view.network.networks.length === 0
        x: 9
        height: 28
        verticalAlignment: Text.AlignVCenter
        kindName: "meta"
        text: I18n.t(!ShellState.wifi ? "net.wifi_dimmed" : (view.network.networksLoaded ? "net.none" : "net.searching"))
    }
    Repeater {
        model: ShellState.wifi ? view.network.networks : []
        Column {
            id: entry
            required property var modelData
            width: parent.width
            spacing: 2

            ListRow {
                label: entry.modelData.ssid
                dot: false
                selected: entry.modelData.isActive
                clickable: !entry.modelData.isActive
                onPressed: view.network.pressNet(entry.modelData)
                meta: view.network.isOccupied === entry.modelData.ssid ? I18n.t("net.connecting")
                    : I18n.t(entry.modelData.isActive ? "net.connected"
                    : (entry.modelData.wasSaved ? "net.saved"
                    : (entry.modelData.safety === "" ? "net.open" : "net.protected")))
            }
            Rectangle {
                visible: view.network.askingKey === entry.modelData.ssid
                width: parent.width
                height: 34
                radius: Theme.capsule(height)
                color: Theme.hoverSoft

                TextInput {
                    id: field
                    x: 11
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 11 - joinUp.width - 14
                    color: Theme.text
                    font.family: Paths.fontName
                    font.pixelSize: Theme.bodySize
                    echoMode: TextInput.Password
                    passwordCharacter: "•"
                    activeFocusOnTab: true
                    Accessible.role: Accessible.EditableText
                    Accessible.name: I18n.t("net.password_for", { name: entry.modelData.ssid })
                    Accessible.passwordEdit: true
                    Accessible.focusable: true
                    clip: true
                    selectByMouse: true
                    onAccepted: view.network.joining()
                    onTextEdited: view.network.shownKey = text

                    Component.onCompleted: {
                        if (field.parent.visible) {
                            field.text = view.network.shownKey
                            field.forceActiveFocus()
                        }
                    }
                    Connections {
                        target: field.parent
                        function onVisibleChanged() {
                            field.text = ""
                            if (field.parent.visible)
                                field.forceActiveFocus()
                        }
                    }
                    Label {
                        visible: field.text.length === 0
                        anchors.verticalCenter: parent.verticalCenter
                        kindName: "meta"
                        text: I18n.t("net.password")
                    }
                }
                ButtonPill {
                    id: joinUp
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 26
                    label: I18n.t("net.joining")
                    onPressed: view.network.joining()
                }
            }
        }
    }
    NoticeNet {
        visible: view.network.noticeMsg !== "" && !view.network.noticeIsBluetooth
        text: view.network.noticeMsg
    }
}
