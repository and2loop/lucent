// SPDX-License-Identifier: GPL-3.0-or-later
// Which applications are using the microphone, the camera or the screen.

pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    function nameOfApp(raw, fallback) {
        var s = String(raw || "").replace(/^\./, "").replace(/-wr(a(p(p(ed?)?)?)?)?$/, "")
        if (s === "wf-recorder")
            return I18n.t("priv.recording")
        var e = s !== "" ? DesktopEntries.heuristicLookup(s) : null
        return e && e.name ? e.name : fallback
    }

    function nodeName(n) {
        if (!n)
            return I18n.t("priv.one_app")
        var p = n.properties || {}
        var bin = p["application.process.binary"] || ""
        if (bin === "wf-recorder" || n.name === "wf-recorder" || p["application.name"] === "lucent-record")
            return I18n.t("priv.recording")
        var appName = p["application.name"] || n.nickname || p["node.nick"] || n.description || n.name || I18n.t("priv.one_app")
        return root.nameOfApp(appName, appName)
    }

    function nodeClass(n) {
        return String((n.properties || {})["media.class"] || "")
    }

    readonly property var _pw: {
        var mic = [], cameraDevice = [], consumers = Object.create(null)
        var idsByMac = Object.create(null), namesById = Object.create(null)

        var ofCast = NiriState.casts.map(function (c) { return c.pw_node_id })
        var groups = Pipewire.linkGroups.values
        for (var i = 0; i < groups.length; i++) {
            var lg = groups[i]
            if (!lg)
                continue
            var src = lg.source
            var dst = lg.target
            if (!src || !dst || !(dst.isStream || root.nodeClass(dst).indexOf("Stream/Input") === 0))
                continue

            if (!consumers[src.id])
                consumers[src.id] = []
            consumers[src.id].push(dst)
            if (ShellState.grabWatchdog > 0 && String((dst.properties || {})["lucent.recordingInfo"]) === String(ShellState.grabWatchdog))
                continue
            if (lg.state !== PwLinkState.Active || src.isSink || src.isStream)
                continue
            var type = root.nodeClass(src)
            var label = root.nodeName(dst)
            if ((src.audio || type.indexOf("Audio/Source") === 0) && dst.audio) {
                if (idsByMac[label] === undefined) {
                    idsByMac[label] = mic.length
                    mic.push({ app: label, nodes: [] })
                }
                mic[idsByMac[label]].nodes.push(dst)
            } else if (type === "Video/Source" && ofCast.indexOf(src.id) < 0) {
                if (namesById[label] === undefined) {
                    namesById[label] = cameraDevice.length
                    cameraDevice.push({ app: label, nodes: [] })
                }
                cameraDevice[namesById[label]].nodes.push(dst)
            }
        }
        return { mic: mic, cameraDevice: cameraDevice, consumers: consumers }
    }

    PwObjectTracker {
        objects: {
            var l = []
            var groups = Pipewire.linkGroups.values
            for (var i = 0; i < groups.length; i++) {
                var lg = groups[i]
                if (!lg)
                    continue
                l.push(lg)
                if (lg.source) l.push(lg.source)
                if (lg.target) l.push(lg.target)
            }
            return l
        }
    }

    property var _comm: Object.create(null)
    function _pruneComm() {
        var live = Object.create(null)
        var cs = NiriState.casts
        for (var i = 0; i < cs.length; i++)
            if (cs[i].kind === "WlrScreencopy" && cs[i].pid > 0)
                live[cs[i].pid] = true
        var isClean = Object.create(null), swap = false
        for (var k in _comm) {
            if (live[k])
                isClean[k] = _comm[k]
            else
                swap = true
        }
        if (swap)
            _comm = isClean
    }
    Connections {
        target: NiriState
        function onCastsChanged() { root._pruneComm() }
    }
    Instantiator {
        model: NiriState.casts.filter(function (c) { return c.kind === "WlrScreencopy" && c.pid > 0 })
        delegate: FileView {
            id: reading
            required property var modelData
            path: "/proc/" + modelData.pid + "/comm"
            printErrors: false
            onLoaded: {
                var m = Object.assign(Object.create(null), root._comm)
                m[modelData.pid] = text().trim()
                root._comm = m
            }
        }
    }

    function _castTarget(c) {
        var t = c.target
        if (t && t.Output)
            return Displays.isInternal(t.Output.name) ? I18n.t("priv.screen_laptop") : I18n.t("priv.screen_external")
        if (t && t.Window) {
            var inf = NiriState.infoWindow(t.Window.id)
            var title = inf ? (inf.title || inf.app) : ""
            return title ? I18n.t("priv.window_name", { name: title }) : I18n.t("priv.one_window")
        }
        return c.is_dynamic_target ? I18n.t("priv.no_choose") : I18n.t("priv.no_content")
    }

    readonly property var usages: {
        var res = []
        var casts = NiriState.casts
        for (var i = 0; i < casts.length; i++) {
            var c = casts[i]

            if (ShellState.isRecording && ShellState.grabPid > 0 && c.pid === ShellState.grabPid)
                continue

            if (Displays.duplicating && c.kind === "WlrScreencopy" && c.pid > 0 && Displays.mirrorsPids.indexOf(Number(c.pid)) >= 0) {
                if (!res.some(function (u) { return u.keyName === "isDuplicate" }))
                    res.push({ keyName: "isDuplicate", kindName: "screen", app: I18n.t("priv.mirror"), detailText: "",
                               own: true, actionName: "stop", muted: false, sessionId: -1, nodes: [] })
                continue
            }
            var app
            if (c.kind === "WlrScreencopy")
                app = root.nameOfApp(root._comm[c.pid], I18n.t("priv.one_app"))
            else {
                var cons = c.pw_node_id !== null && c.pw_node_id !== undefined ? root._pw.consumers[c.pw_node_id] : null
                app = cons && cons.length > 0 ? root.nodeName(cons[0]) : I18n.t("priv.one_app")
            }
            res.push({
                keyName: "screenName-" + c.stream_id,
                kindName: "screen",
                app: app,
                detailText: root._castTarget(c),
                own: false,
                actionName: c.kind === "PipeWire" ? "stop" : "",
                muted: false,
                sessionId: c.session_id,
                nodes: []
            })
        }
        var cameras = root._pw.cameraDevice
        for (var j = 0; j < cameras.length; j++)
            res.push({ keyName: "cameraDevice-" + cameras[j].app, kindName: "cameraDevice", app: cameras[j].app, detailText: I18n.t("priv.camera"),
                       own: false, actionName: "", muted: false, sessionId: -1, nodes: cameras[j].nodes })
        var micros = root._pw.mic
        for (var k = 0; k < micros.length; k++) {
            var everything = true
            for (var q = 0; q < micros[k].nodes.length; q++)
                if (!(micros[k].nodes[q].audio && micros[k].nodes[q].audio.muted))
                    everything = false
            res.push({ keyName: "mic-" + micros[k].app, kindName: "mic", app: micros[k].app,
                       detailText: everything ? I18n.t("audio.muted") : I18n.t("audio.mic"),
                       own: false, actionName: "mute", muted: everything, sessionId: -1, nodes: micros[k].nodes })
        }
        return res
    }

    readonly property var foreign: usages.filter(function (u) { return !u.own })
    readonly property bool inUse: foreign.length > 0
    readonly property bool hasDisplays: foreign.some(function (u) { return u.kindName === "screen" })
    readonly property bool hasCamera: usages.some(function (u) { return u.kindName === "cameraDevice" })
    readonly property bool hasMicrophone: usages.some(function (u) { return u.kindName === "mic" })

    readonly property bool microphoneMuted: {
        var source = Pipewire.defaultAudioSource
        if (source && source.audio && source.audio.muted)
            return true
        var m = usages.filter(function (u) { return u.kindName === "mic" })
        return m.length > 0 && m.every(function (u) { return u.muted })
    }

    readonly property var microphoneApps: usages.filter(function (u) { return u.kindName === "mic" }).map(function (u) { return u.app })

    readonly property string summaryText: {
        var parts = []
        var p = foreign.filter(function (u) { return u.kindName === "screen" }).map(function (u) { return u.app })
        var c = usages.filter(function (u) { return u.kindName === "cameraDevice" }).map(function (u) { return u.app })
        var m = microphoneApps
        if (p.length > 0)
            parts.push(I18n.t("priv.v_screen", { text: p.join(", ") }))
        if (c.length > 0)
            parts.push(I18n.t("priv.v_camera", { text: c.join(", ") }))
        if (m.length > 0)
            parts.push(I18n.t(microphoneMuted ? "priv.v_mic_mute" : "priv.v_mic", { text: m.join(", ") }))
        return parts.join(" · ")
    }

    readonly property string tooltip: {
        if (foreign.length < 2)
            return summaryText
        var things = []
        if (hasDisplays)
            things.push(I18n.t("priv.screen_min"))
        if (hasCamera)
            things.push(I18n.t("priv.camera_min"))
        if (hasMicrophone)
            things.push(microphoneMuted ? I18n.t("priv.mic_mute_min") : I18n.t("priv.mic_min"))
        return I18n.t("audio.in_use", { apps: things.join(", ") })
    }

    function act(usage) {
        if (usage.actionName === "stop") {
            if (usage.keyName === "isDuplicate")
                Displays.choose("extend")
            else
                NiriState.stopCast(usage.sessionId)
        } else if (usage.actionName === "mute") {
            var mute = !usage.muted
            for (var i = 0; i < usage.nodes.length; i++)
                if (usage.nodes[i].audio)
                    usage.nodes[i].audio.muted = mute
        }
    }
}
