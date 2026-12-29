// SPDX-License-Identifier: GPL-3.0-or-later
// Volume, microphone, brightness and night light.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Scope {
    id: store

    signal noticeOsd(string kindName, var val, int cap)

    readonly property var outputName: Pipewire.defaultAudioSink
    readonly property int volume: outputName && outputName.audio ? Math.round(outputName.audio.volume * 100) : -1
    readonly property bool muted: outputName && outputName.audio ? outputName.audio.muted : false

    readonly property var entry: Pipewire.defaultAudioSource
    readonly property int microphoneVolume: entry && entry.audio ? Math.round(entry.audio.volume * 100) : -1
    readonly property bool microphoneMuted: entry && entry.audio ? entry.audio.muted : false

    readonly property var microphoneUsers: Privacy.microphoneApps
    readonly property bool microphoneInUse: Privacy.hasMicrophone

    PwObjectTracker {
        objects: {
            var l = []
            if (store.outputName) l.push(store.outputName)
            if (store.entry) l.push(store.entry)
            return l
        }
    }

    function setVolume(v) {
        if (outputName && outputName.audio)
            outputName.audio.volume = Math.max(0, Math.min(1, v))
    }
    function toggleMute() {
        Quickshell.execDetached([Paths.wpctl, "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
    }
    function setMicrophoneVolume(v) {
        if (entry && entry.audio)
            entry.audio.volume = Math.max(0, Math.min(1, v))
    }
    function toggleMicrophoneMute() {
        Quickshell.execDetached([Paths.wpctl, "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
    }

    property int pendingSteps: 0
    property int _pendingVolume: 0
    Process {
        id: volumeSetter
        onExited: {
            store.noticeOsd("volume", undefined, store._pendingVolume)
            store.flushVolume()
        }
    }
    function stepVolume(steps) {
        if (!steps)
            return
        pendingSteps += steps
        flushVolume()
    }
    function flushVolume() {
        if (volumeSetter.running || pendingSteps === 0)
            return
        var n = Math.max(-20, Math.min(20, pendingSteps))
        pendingSteps = 0
        _pendingVolume = n > 0 && volume >= 100 ? 1 : (n < 0 && volume === 0 ? -1 : 0)
        volumeSetter.command = [Paths.wpctl, "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@",
            (Math.abs(n) * 5) + "%" + (n > 0 ? "+" : "-")]
        volumeSetter.running = true
    }

    property int brightness: -1
    property int _brightnessPending: -1
    property bool _brightnessOsdPending: false
    property int _brightnessSteps: 0
    property int _pendingBrightness: 0

    Process {
        id: brightnessReader
        command: [Paths.brightnessctl, "-m", "info"]
        stdout: StdioCollector {
            onStreamFinished: {

                var c = text.trim().split(",")
                if (c.length >= 5) {
                    var max = parseInt(c[4])
                    var cur = parseInt(c[2])
                    if (max > 0 && !isNaN(cur))
                        store.brightness = Math.round(cur * 100 / max)
                }
                if (store._brightnessSteps !== 0)
                    store._flushBrightness()
            }
        }
    }
    function readBrightness() {
        if (!brightnessReader.running)
            brightnessReader.running = true
    }
    Process {
        id: brightnessSetter
        onExited: {
            if (store._brightnessOsdPending) {
                store._brightnessOsdPending = false
                store.noticeOsd("brightness", store.brightness, store._pendingBrightness)
            }
            if (store._brightnessPending >= 0) {
                var v = store._brightnessPending
                store._brightnessPending = -1
                store.setBrightness(v)
            } else if (store._brightnessSteps !== 0) {
                store._flushBrightness()
            }
        }
    }
    function setBrightness(v) {
        v = Math.max(5, Math.min(100, Math.round(v)))
        brightness = v
        if (brightnessSetter.running) {
            _brightnessPending = v
            return
        }
        brightnessSetter.command = [Paths.brightnessctl, "-q", "set", v + "%"]
        brightnessSetter.running = true
    }
    function stepBrightness(steps) {
        if (!steps)
            return
        _brightnessSteps += steps
        if (brightness < 0) {
            readBrightness()
            return
        }
        _flushBrightness()
    }
    function _flushBrightness() {
        if (brightnessSetter.running || _brightnessSteps === 0)
            return
        var n = Math.max(-20, Math.min(20, _brightnessSteps))
        _brightnessSteps = 0
        var base = brightness < 0 ? 50 : brightness

        var goal = Math.max(Math.min(base, 5), Math.min(100, base + n * 5))
        _pendingBrightness = goal === base ? (n > 0 ? 1 : -1) : 0
        brightness = goal
        _brightnessOsdPending = true
        brightnessSetter.command = [Paths.brightnessctl, "-q", "set", goal + "%"]
        brightnessSetter.running = true
    }

    property bool _destroying: false
    property bool nightLightOn: false
    property int _retryNight: 2000
    Process {
        id: nightReader
        command: [Paths.systemctl, "--user", "is-active", "lucent-night-light"]
        stdout: StdioCollector {
            onStreamFinished: store.nightLightOn = text.trim() === "active"
        }
    }
    Timer {
        id: nightDebounce
        interval: 150
        onTriggered: {
            if (!store._destroying && !nightReader.running)
                nightReader.running = true
        }
    }
    Process {
        id: nightMonitor
        running: true
        command: [
            Paths.setpriv, "--pdeathsig", "TERM", "--",
            Paths.busctl, "--user", "monitor", "--json=short",
            "--match", "type='signal',sender='org.freedesktop.systemd1',interface='org.freedesktop.systemd1.Manager',member='JobRemoved'",
            "--match", "type='signal',sender='org.freedesktop.systemd1',path='/org/freedesktop/systemd1/unit/lucent_2dnight_2dlight_2eservice',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged'"
        ]
        stdout: SplitParser {
            onRead: line => {
                store._retryNight = 2000
                if (line.indexOf("lucent_2dnight_2dlight") >= 0)
                    nightDebounce.restart()
            }
        }
        onExited: {
            if (store._destroying)
                return
            nightRestarter.interval = store._retryNight
            store._retryNight = Math.min(30000, store._retryNight * 2)
            nightRestarter.restart()
        }
    }
    Timer {
        id: nightRestarter
        onTriggered: if (!store._destroying) nightMonitor.running = true
    }
    function setNightLight(v) {
        Quickshell.execDetached([Paths.systemctl, "--user", v ? "start" : "stop", "lucent-night-light"])
        nightLightOn = v
    }

    Component.onCompleted: {
        readBrightness()
        nightReader.running = true
    }
    Component.onDestruction: {
        _destroying = true
        nightRestarter.stop()
        nightDebounce.stop()
        if (nightMonitor.running) nightMonitor.running = false
        if (nightReader.running) nightReader.running = false
        if (brightnessReader.running) brightnessReader.running = false
        if (brightnessSetter.running) brightnessSetter.running = false
        if (volumeSetter.running) volumeSetter.running = false
    }
}
