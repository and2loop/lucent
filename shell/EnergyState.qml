// SPDX-License-Identifier: GPL-3.0-or-later
// Battery, power profiles and lid mode.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Scope {
    id: store

    signal chargerChanged()

    readonly property string powerSupplyDir: Quickshell.env("LUCENT_SYS_ENERGY") || "/sys/class/power_supply"
    property string batteryName: ""
    property bool _batterySearched: false
    readonly property bool batteryPresent: _batterySearched ? batteryName !== "" : batteryList
    readonly property bool hasBattery: batteryPresent
    Process {
        id: batteryFinder
        running: true
        command: [Paths.sh, "-c", "for d in \"$1\"/BAT*; do [ -e \"$d\" ] && { printf '%s' \"${d##*/}\"; break; }; done; true",
            "sh", store.powerSupplyDir]
        stdout: StdioCollector {
            onStreamFinished: {
                store.batteryName = text.trim()
                store._batterySearched = true
            }
        }
    }

    property bool profilesAvailable: false
    readonly property bool hasPerformance: profilesAvailable && PowerProfiles.hasPerformanceProfile
    readonly property string profileName: {
        if (!profilesAvailable)
            return ""
        if (PowerProfiles.profile === PowerProfile.PowerSaver)
            return "power-saver"
        return PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    }
    function setProfile(label) {
        if (!profilesAvailable)
            return false
        if (label === "power-saver")
            PowerProfiles.profile = PowerProfile.PowerSaver
        else if (label === "balanced")
            PowerProfiles.profile = PowerProfile.Balanced
        else if (label === "performance" && hasPerformance)
            PowerProfiles.profile = PowerProfile.Performance
        else
            return false
        return true
    }
    Process {
        id: profilesProbe
        running: true
        command: [Paths.sh, "-c", "command -v \"$1\" >/dev/null 2>&1 && \"$1\" get >/dev/null 2>&1", "sh", Paths.powerprofilesctl]
        onExited: code => store.profilesAvailable = code === 0
    }

    property var _noNet: undefined
    Timer {
        running: true
        interval: 3000
        onTriggered: store._noNet = UPower.onBattery
    }
    Timer {
        id: chargerDebounce
        interval: 500
        onTriggered: {
            if (store._noNet === undefined || store._noNet === UPower.onBattery)
                return
            store._noNet = UPower.onBattery
            if (store.batteryList)
                store.chargerChanged()
        }
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            chargerDebounce.restart()
        }
    }

    readonly property var batteryDevice: UPower.displayDevice
    readonly property bool batteryList: batteryDevice && batteryDevice.ready && batteryDevice.isPresent
    readonly property int upowerState: batteryList ? batteryDevice.state : UPowerDeviceState.Unknown
    readonly property int batteryInfo: batteryList ? Math.round(batteryDevice.percentage * 100) : -1
    readonly property bool pluggedIn: !UPower.onBattery
    readonly property bool charging: upowerState === UPowerDeviceState.Charging
    readonly property real watts: batteryList && isFinite(batteryDevice.changeRate)
        ? Math.abs(batteryDevice.changeRate) : 0
    readonly property real timeUntilEmpty: batteryList ? batteryDevice.timeToEmpty : 0
    readonly property real timeUntilFull: batteryList ? batteryDevice.timeToFull : 0
    property bool caring: false

    function formatDuration(seconds) {
        if (!isFinite(seconds) || seconds < 60)
            return ""
        var totalMin = Math.round(seconds / 60)
        var h = Math.floor(totalMin / 60)
        var m = totalMin % 60
        if (h > 0 && m > 0)
            return h + " h " + m + " min"
        if (h > 0)
            return h + " h"
        return m + " min"
    }

    readonly property string batteryTimeRemaining: {
        if (!batteryList)
            return ""
        if (upowerState === UPowerDeviceState.FullyCharged)
            return I18n.t("energy.loaded")
        if (upowerState === UPowerDeviceState.Charging) {
            var dCharge = formatDuration(timeUntilFull)
            return dCharge !== "" ? I18n.t("energy.full_in", { time: dCharge }) : I18n.t("energy.charging")
        }
        if (upowerState === UPowerDeviceState.Discharging) {
            var dEmpty = formatDuration(timeUntilEmpty)
            return dEmpty !== "" ? I18n.t("energy.remain", { time: dEmpty }) : I18n.t("energy.computing")
        }
        if (pluggedIn)
            return I18n.t(caring && (upowerState === UPowerDeviceState.PendingCharge || batteryInfo >= 55)
                ? "energy.limit" : "energy.no_load")
        return ""
    }

    FileView {
        id: chargeLimitFile
        path: store.batteryName !== "" ? store.powerSupplyDir + "/" + store.batteryName + "/charge_types" : ""
        printErrors: false
        onLoaded: store.caring = text().indexOf("[Long_Life]") >= 0
    }
    function applyLimit() {
        chargeLimitFile.reload()
    }

    Connections {
        target: UPower
        function onOnBatteryChanged() {
            store.applyLimit()
        }
    }

    property bool lidMode: false
    Process {
        id: inhibitor
        running: store.lidMode
        command: [Paths.setpriv, "--pdeathsig", "TERM", "--", Paths.systemdInhibit,
            "--what=handle-lid-switch", "--who=lucent-panel",
            "--why=Mode lid isActive", "--mode=block", Paths.sleep, "infinity"]

        onExited: store.lidMode = false
    }

    Component.onCompleted: applyLimit()
    Component.onDestruction: {
        if (inhibitor.running) inhibitor.running = false
        if (batteryFinder.running) batteryFinder.running = false
        if (profilesProbe.running) profilesProbe.running = false
    }
}
