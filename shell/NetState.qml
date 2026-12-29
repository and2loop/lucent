// SPDX-License-Identifier: GPL-3.0-or-later
// Wi-Fi and Bluetooth state, read when D-Bus announces a change.

import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: store

    signal resumed()
    property bool _destroying: false

    property bool wifi: true
    property string ssid: ""
    property int strength: 0
    property bool bt: false
    property var btConnected: []
    property int _retryNetwork: 2000

    readonly property int wifiLevel: !wifi || ssid === "" ? 0 : (strength >= 60 ? 3 : (strength >= 35 ? 2 : 1))

    Process {
        id: networkReader
        command: [Paths.lucentPanel, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(text)
                    store.wifi = d.wifi
                    store.ssid = d.ssid
                    store.strength = d.strength
                    store.bt = d.bt
                    store.btConnected = d.btConnected
                } catch (e) {
                }
            }
        }
    }
    function readNetwork() {
        if (!networkReader.running)
            networkReader.running = true
    }
    Timer {
        id: networkDebounce
        interval: 600
        onTriggered: if (!store._destroying) store.readNetwork()
    }
    Timer {
        id: resumeDebounce
        interval: 1000
        onTriggered: {
            if (store._destroying)
                return
            store.resumed()
        }
    }
    property bool _waitingResumption: false
    property bool _onBluez: false
    Process {
        id: networkMonitor
        running: true
        command: [
            Paths.setpriv, "--pdeathsig", "TERM", "--",
            Paths.dbusMonitor, "--system",
            "type='signal',interface='org.freedesktop.NetworkManager',member='StateChanged'",
            "type='signal',interface='org.freedesktop.DBus.Properties',path_namespace='/org/freedesktop/NetworkManager',arg0='org.freedesktop.NetworkManager'",
            "type='signal',interface='org.freedesktop.DBus.Properties',path_namespace='/org/freedesktop/NetworkManager/ActiveConnection'",
            "type='signal',interface='org.freedesktop.DBus.Properties',path_namespace='/org/bluez',arg0='org.bluez.Adapter1'",
            "type='signal',interface='org.freedesktop.DBus.Properties',path_namespace='/org/bluez',arg0='org.bluez.Device1'",
            "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"
        ]
        stdout: SplitParser {
            onRead: line => {
                store._retryNetwork = 2000
                if (line.indexOf("member=PrepareForSleep") >= 0) {
                    store._waitingResumption = true
                    store._onBluez = false
                } else if (store._waitingResumption) {
                    store._waitingResumption = false
                    if (line.indexOf("boolean false") >= 0)
                        resumeDebounce.restart()
                } else if (line.indexOf("signal ") === 0) {
                    if (line.indexOf("path=/org/bluez") >= 0) {
                        store._onBluez = true
                    } else {
                        store._onBluez = false
                        networkDebounce.restart()
                    }
                } else if (store._onBluez && (line.indexOf('"Powered"') >= 0 || line.indexOf('"Connected"') >= 0)) {
                    store._onBluez = false
                    networkDebounce.restart()
                }
            }
        }
        onExited: {
            if (store._destroying)
                return
            networkRestarter.interval = store._retryNetwork
            store._retryNetwork = Math.min(30000, store._retryNetwork * 2)
            networkRestarter.restart()
        }
    }
    Timer {
        id: networkRestarter
        onTriggered: if (!store._destroying) networkMonitor.running = true
    }

    property var networks: []
    property bool networksLoaded: false
    property string isOccupied: ""
    property string askingKey: ""
    property string shownKey: ""
    property var failure: null
    readonly property string noticeMsg: failure ? I18n.t(failure.keyName, failure.params) : ""
    readonly property bool noticeIsBluetooth: failure !== null && failure.bt
    property bool wifiBusy: false
    property bool btBusy: false

    function loadNetworks(rescan) {
        if (!networksReader.running) {
            networksReader.command = [Paths.lucentPanel, "networks", rescan]
            networksReader.running = true
        }
    }

    function openNetworks() {
        readNetwork()
        loadNetworks("auto")
    }

    function forgetKey() {
        shownKey = ""
        askingKey = ""
    }
    function setWifi(v) {
        if (order("wifi", ["wifi", v ? "on" : "off"])) {
            wifiBusy = true
            wifi = v
        }
    }
    function setBluetooth(v) {
        if (order("bt", [v ? "bt-on" : "bt-off"]))
            btBusy = true
    }
    function toggleDevice(mac, connected, label) {
        if (isOccupied === "" && order("bt", [connected ? "bt-disconnect" : "bt-connect", mac], null, label))
            isOccupied = mac
    }
    Process {
        id: networksReader
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    store.networks = JSON.parse(text).slice(0, 6)
                } catch (e) {
                    store.networks = []
                }
                store.networksLoaded = true
            }
        }
    }
    Process {
        id: orderRunner
        property string kindName: ""
        property string goal: ""
        property bool hasKey: false
        property string keyName: ""
        stderr: StdioCollector { id: orderErrors }
        onStarted: {
            if (orderRunner.hasKey) {
                write(orderRunner.keyName + "\n")
                orderRunner.keyName = ""
                stdinEnabled = false
            }
        }
        onExited: (code, status) => {
            orderRunner.keyName = ""
            if (code !== 0) {
                store.failure = store.explain(kindName, code, orderErrors.text || "", goal)

                var cause = store.classify(orderErrors.text || "", goal)
                if (kindName === "connect" && (cause === "key" || (hasKey && cause === "bad_length")))
                    store.askingKey = goal
            }
            store.isOccupied = ""
            store.wifiBusy = false
            store.btBusy = false
            if (kindName !== "bt")
                store.loadNetworks("no")
            store.readNetwork()
        }
    }

    function classify(err, ssid) {
        var e = String(err)
        if (ssid) {
            var n = String(ssid)
            var shapes = ["'" + n + "'", "\"" + n + "\"", "«" + n + "»"]
            if (n.length >= 4)
                shapes.push(n)
            for (var i = 0; i < shapes.length; i++)
                e = e.split(shapes[i]).join("«red»")
        }
        if (/not authori[sz]ed|polkit|insufficient privileges|permission denied/i.test(e))
            return "polkit"
        if (/802-11-wireless-security\.psk\b.*\binvalid\b/i.test(e))
            return "bad_length"
        if (/\(53\)|no network with ssid|could not be found|\bnot found\b|no suitable/i.test(e))
            return "out_of_range"
        if (/\(5\)|ip configuration|\bdhcp\b/i.test(e))
            return "dhcp"
        if (/\(7\)|secrets were required|no secrets|4-way|\bpsk\b|\bauth(entication)?\b|password rejected/i.test(e))
            return "key"
        if (/timeout|timed out/i.test(e))
            return "timeout"
        if (/802\.1X|WEP|profileName/.test(e))
            return "manual"
        return "other"
    }

    function explain(kindName, code, err, goal) {
        var p = { name: goal }
        function f(keyName) {
            return { bt: kindName === "bt", keyName: keyName, params: p }
        }
        if (kindName === "connect") {
            switch (classify(err, goal)) {
            case "polkit":
                return f("net.e_permission")
            case "bad_length":
                return f("net.e_length")
            case "out_of_range":
                return f("net.e_out_of_range")
            case "dhcp":
                return f("net.e_dhcp")
            case "key":
                return f(orderRunner.hasKey ? "net.e_key" : "net.e_key_saved")
            case "timeout":
                return f("net.e_timeout")
            case "manual":
                return f("net.e_manual")
            }
            return f("net.e_connect")
        }
        if (kindName === "wifi") {
            if (/not authori[sz]ed|polkit/i.test(err))
                return f("net.e_wifi_permission")
            return f(/rfkill|blocked|hardware/i.test(err) ? "net.e_wifi_locked" : "net.e_wifi")
        }
        if (kindName === "bt") {
            if (/blocked|rfkill/i.test(err))
                return f("bt.e_locked")
            if (/no default controller|not ready|notready/i.test(err))
                return f("bt.e_not_ready")
            if (goal !== "") {
                if (code === 124)
                    return f("bt.e_not_responding_name")
                if (/not available|does not exist/i.test(err.split(goal).join("")))
                    return f("bt.e_far")
                return f("bt.e_connect")
            }
            return f("bt.e_other")
        }
        return f("net.e_other")
    }
    function order(kindName, args, keyName, goal) {
        if (orderRunner.running)
            return false
        failure = null
        orderRunner.kindName = kindName
        orderRunner.goal = goal || ""
        orderRunner.hasKey = !!keyName
        orderRunner.keyName = keyName || ""
        orderRunner.stdinEnabled = orderRunner.hasKey
        orderRunner.command = [Paths.lucentPanel].concat(args)
        orderRunner.running = true
        return true
    }
    function pressNet(r) {
        if (r.isActive || isOccupied !== "")
            return
        if (askingKey === r.ssid) {
            askingKey = ""
        } else if (r.wasSaved || r.safety === "") {
            askingKey = ""
            if (order("connect", ["connect", r.ssid], null, r.ssid))
                isOccupied = r.ssid
        } else if (/802\.1X|WEP/.test(r.safety)) {

            askingKey = ""
            ShellState.close()
            ShellState.launch([Paths.nmEditor])
        } else {
            shownKey = ""
            askingKey = r.ssid
        }
    }
    function joining() {
        if (shownKey.length === 0)
            return
        var ssid = askingKey

        if (order("connect", ["connect", ssid, "--password"], shownKey, ssid))
            isOccupied = ssid

        forgetKey()
    }

    Component.onCompleted: readNetwork()
    Component.onDestruction: {
        _destroying = true
        networkRestarter.stop()
        networkDebounce.stop()
        resumeDebounce.stop()
        if (networkMonitor.running) networkMonitor.running = false
        if (networkReader.running) networkReader.running = false
        if (networksReader.running) networksReader.running = false
        if (orderRunner.running) orderRunner.running = false
    }
}
