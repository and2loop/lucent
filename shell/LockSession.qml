// SPDX-License-Identifier: GPL-3.0-or-later
// State of the lock: typed password, PAM conversation, errors and network.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.UPower

Scope {
    id: lockscreen

    property string keyName: ""
    property bool checking: false
    property bool exiting: false
    property bool drop: false
    property bool released: false
    property var views: []
    property var photos: Object.create(null)
    property string noticeMsg: ""
    property int attempts: 0
    property int errorCount: 0
    property int keycapRevision: 0
    property bool uppercase: false
    property bool rest: false

    readonly property var batteryDevice: UPower.displayDevice
    readonly property bool batteryList: batteryDevice && batteryDevice.ready && batteryDevice.isPresent
    readonly property int batteryInfo: batteryList ? Math.round(batteryDevice.percentage * 100) : -1
    readonly property bool charging: batteryList && batteryDevice.state === UPowerDeviceState.Charging
    readonly property bool pluggedIn: !UPower.onBattery
    property int networkLevel: -1
    property string distribution: ""

    readonly property string stateFolder: Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") + "/lucent-lockscreen" : ""

    function dispatch() {
        if (checking || exiting || keyName.length === 0)
            return
        activity()
        noticeMsg = ""
        checking = true
        if (!pam.start()) {
            checking = false
            noticeMsg = I18n.t("lock.no_checked")
            errorCount++
        }
    }

    function typing() {
        keycapRevision++
        if (noticeMsg !== "" && !checking)
            noticeMsg = ""
        activity()
        waitCaps.restart()
    }

    function errorPam(error) {
        if (error === PamError.StartFailed)
            return I18n.t("lock.no_checked")
        if (error === PamError.TryAuthFailed)
            return I18n.t("lock.no_checked")
        return I18n.t("lock.no_checked_wait")
    }

    function messagePam(m, isError, previous) {
        var min = m.match(/(\d+)\s*minutes?\s+left\s+to\s+unlock/i)
        if (min)
            return min[1] === "1" ? I18n.t("lock.wait_1") : I18n.t("lock.wait", { n: min[1] })
        var sec = m.match(/(\d+)\s*seconds?\s+left\s+to\s+unlock/i)
        if (sec)
            return I18n.t("lock.wait_s", { n: sec[1] })
        if (/\blocked\b|lock(ed)? out|bloquead/i.test(m))
            return /wait \d/.test(previous || "") ? previous : I18n.t("lock.locked_minutes")
        if (/expired|expiredId/i.test(m))
            return I18n.t("lock.expired")
        if (isError === false)
            return ""
        if (/authentication failure|incorrect|wrong/i.test(m))
            return I18n.t("lock.wrong")
        return m
    }

    function activity() {
        rest = false
        timerRest.restart()
    }

    function open() {
        exiting = true
        keyName = ""
        var pending = views.length
        var fresh = Object.create(null)
        views.forEach(function (v) {
            v.photograph(function (label, photo) {
                fresh[label] = photo
                if (--pending === 0) {
                    lockscreen.photos = fresh
                    lockscreen.addDrop()
                }
            })
        })

        noPhoto.start()
    }
    function addDrop() {
        if (drop)
            return
        noPhoto.stop()
        drop = true
        dropDelay.start()
    }

    property var painted: Object.create(null)
    function dropPainted(label) {
        painted[label] = true
        if (Quickshell.screens.every(s => painted[s.name]))
            gpuMargin.start()
    }

    function release() {
        if (!exiting || !latch.locked)
            return
        dropDelay.stop()
        gpuMargin.stop()
        latch.locked = false
        if (stateFolder !== "")
            markUnlocked.setText(String(Date.now()) + "\n")
    }
    Timer {
        id: noPhoto
        interval: 100
        onTriggered: lockscreen.addDrop()
    }
    Timer {
        id: gpuMargin
        interval: 34
        onTriggered: lockscreen.release()
    }

    Timer {
        id: dropDelay
        interval: 150
        onTriggered: lockscreen.release()
    }

    PamContext {
        id: pam
        configDirectory: Paths.pamDir
        config: Paths.pamService
        property int questions: 0
        property string noticePam: ""

        onActiveChanged: {
            if (active) {
                questions = 0
                noticePam = ""
            }
        }
        onPamMessage: {
            if (responseRequired) {
                if (questions++ === 0)
                    respond(lockscreen.keyName)
                else
                    abort()
            } else if (message !== "") {

                var t = lockscreen.messagePam(message, messageIsError, noticePam)
                if (t !== "") {
                    noticePam = t
                    lockscreen.noticeMsg = t
                }
            }
        }
        onCompleted: result => {
            lockscreen.checking = false
            if (result === PamResult.Success) {
                lockscreen.open()
                return
            }
            lockscreen.keyName = ""
            lockscreen.attempts++
            lockscreen.noticeMsg = pam.noticePam !== "" ? pam.noticePam
                : (result === PamResult.MaxTries ? I18n.t("lock.toomany")
                : (result === PamResult.Error ? I18n.t("lock.no_checked")
                : I18n.t("lock.wrong")))
            lockscreen.errorCount++
        }
        onError: error => {
            lockscreen.checking = false
            lockscreen.keyName = ""
            lockscreen.noticeMsg = lockscreen.errorPam(error)
            lockscreen.errorCount++
        }
    }

    Timer {
        id: quit
        interval: Theme.durScene + 120
        onTriggered: Qt.quit()
    }

    Variants {
        model: lockscreen.drop ? Quickshell.screens : []
        DropUnlocking {
            ctx: lockscreen
        }
    }

    WlSessionLock {
        id: latch
        locked: true
        onSecureChanged: {
            if (secure && stateFolder !== "")
                markReady.setText(String(Date.now()) + "\n")
        }
        onLockedChanged: {
            if (!locked && lockscreen.exiting) {
                lockscreen.released = true
                quit.start()
            }
        }

        WlSessionLockSurface {
            id: surface
            color: Theme.lockscreenBackdrop
            LockScreen {
                anchors.fill: parent
                ctx: lockscreen
                outputName: surface.screen ? surface.screen.name : ""
            }
        }
    }

    FileView {
        id: markReady
        path: lockscreen.stateFolder !== "" ? lockscreen.stateFolder + "/ready" : ""
        blockWrites: true
        printErrors: false
    }
    FileView {
        id: markUnlocked
        path: lockscreen.stateFolder !== "" ? lockscreen.stateFolder + "/unlocked" : ""
        blockWrites: true
        printErrors: false
    }

    Timer {
        id: timerRest
        interval: 15000
        running: true
        onTriggered: {
            if (lockscreen.keyName.length === 0 && !lockscreen.checking)
                lockscreen.rest = true
        }
    }

    Process {
        id: capsReader
        command: [Paths.caps]
        running: true
        stdout: StdioCollector {
            onStreamFinished: lockscreen.uppercase = text.trim() === "1"
        }
    }
    Timer {
        id: waitCaps
        interval: 120
        onTriggered: {
            if (!capsReader.running)
                capsReader.running = true
        }
    }

    Process {
        id: networkReader
        command: [Paths.lucentPanel, "network-quick"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(text)
                    var s = d.strength || 0
                    lockscreen.networkLevel = !d.wifi || !d.ssid ? 0 : (s >= 60 ? 3 : (s >= 35 ? 2 : 1))
                } catch (e) {
                    lockscreen.networkLevel = -1
                }
            }
        }
    }
    Timer {
        interval: 60000
        running: !lockscreen.rest
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!networkReader.running)
                networkReader.running = true
        }
    }

    readonly property var acronym: ({ "Spanish": "ES", "English (US)": "US", "English (UK)": "GB",
        "Catalan": "CA", "French": "FR", "German": "DE", "Portuguese": "PT" })
    Process {
        command: [Paths.niri, "msg", "--json", "keyboard-layouts"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var d = JSON.parse(text)
                    var n = d.names[d.current_idx] || ""
                    lockscreen.distribution = lockscreen.acronym[n] || n.substring(0, 2).toUpperCase()
                } catch (e) {
                }
            }
        }
    }
}
