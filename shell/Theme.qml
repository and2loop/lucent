// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Single source of colours, sizes and motion. User choices are read from small
// text files in dirName, so scripts can change them while the shell runs.
Singleton {
    id: root

    readonly property string dirName: {
        var d = Quickshell.env("LUCENT_DIR")
        return d ? String(d) : Quickshell.env("HOME") + "/.config/lucent"
    }

    property bool night: compute("")
    property bool reduceMotion: false
    property bool reduceTransparency: false
    property bool noShaders: false
    property bool noWindowAnimations: false
    property bool noSounds: false
    property bool noHover: false

    property bool isReady: false
    Timer {
        interval: 4000
        running: true
        onTriggered: root.isReady = true
    }
    onNightChanged: {
        if (isReady)
            Sounds.playSound("theme")
    }

    function setPalette(n) {
        if (isPalette(n)) {
            palette = n
            paletteFile.setText(n + "\n")
        }
    }
    // Picture chosen for each mode: "builtin:<name>", a file path, or "" for the default.
    property string chosenDayWallpaper: ""
    property string chosenNightWallpaper: ""
    readonly property string dayPicture: picturePath(chosenDayWallpaper, Paths.dayWallpaper)
    readonly property string nightPicture: picturePath(chosenNightWallpaper, Paths.nightWallpaper)
    function picturePath(pick, fallback) {
        if (pick === "builtin:day") return Paths.bundledDay
        if (pick === "builtin:night") return Paths.bundledNight
        if (pick === "builtin:valencia-day") return Paths.valenciaDay
        if (pick === "builtin:valencia-night") return Paths.valenciaNight
        return pick.charAt(0) === "/" ? pick : fallback
    }
    function setWallpaper(forNight, pick) {
        if (forNight) {
            chosenNightWallpaper = pick
            nightWallpaperFile.setText(pick + "\n")
        } else {
            chosenDayWallpaper = pick
            dayWallpaperFile.setText(pick + "\n")
        }
        if (forNight === night)
            wallpaperApplier.restart()
    }
    Timer {
        id: wallpaperApplier
        interval: 150
        onTriggered: Quickshell.execDetached([Paths.lucentMode, "wallpaper"])
    }
    FileView {
        id: dayWallpaperFile
        path: root.dirName + "/wallpaper-day"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.chosenDayWallpaper = String(text()).trim()
        onLoadFailed: root.chosenDayWallpaper = ""
    }
    FileView {
        id: nightWallpaperFile
        path: root.dirName + "/wallpaper-night"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.chosenNightWallpaper = String(text()).trim()
        onLoadFailed: root.chosenNightWallpaper = ""
    }
    function setBar(b) {
        bar = b
        barFile.setText(b + "\n")
    }
    readonly property var textScales: [0.9, 1, 1.15, 1.3]
    property real textScale: 1
    function letter(px) {
        return Math.max(Math.min(px, 12), Math.round(px * textScale))
    }
    function setTextScale(v) {
        textScale = v
        textScaleFile.setText(v.toFixed(2) + "\n")
    }
    FileView {
        id: textScaleFile
        path: root.dirName + "/text-scale"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var v = parseFloat(String(text()).trim())
            root.textScale = root.textScales.indexOf(v) >= 0 ? v : 1
        }
        onLoadFailed: root.textScale = 1
    }

    // Regional formats: the system locale decides until a choice is saved.
    readonly property string clockDefault: Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().indexOf("ap") >= 0 ? "12" : "24"
    readonly property string weekStartDefault: Qt.locale().firstDayOfWeek === Locale.Sunday ? "sunday" : "monday"
    readonly property string unitsDefault: Qt.locale().measurementSystem === Locale.ImperialUSSystem ? "imperial" : "metric"
    property string chosenClock: ""
    property string chosenWeekStart: ""
    property string chosenUnits: ""
    readonly property string clockHours: chosenClock === "12" || chosenClock === "24" ? chosenClock : clockDefault
    readonly property string weekStart: chosenWeekStart === "monday" || chosenWeekStart === "sunday" ? chosenWeekStart : weekStartDefault
    readonly property string units: chosenUnits === "metric" || chosenUnits === "imperial" ? chosenUnits : unitsDefault
    readonly property bool imperial: units === "imperial"

    function timeText(date) {
        return Qt.formatTime(date, clockHours === "12" ? "h:mm AP" : "HH:mm")
    }
    // Large clocks leave the AM/PM mark out.
    function clockText(date) {
        return clockHours === "12" ? timeText(date).split(" ")[0] : timeText(date)
    }
    function degrees(celsius) {
        return Math.round(imperial ? celsius * 9 / 5 + 32 : celsius)
    }
    function speed(kmh) {
        return Math.round(imperial ? kmh * 0.621371 : kmh)
    }
    function setClock(v) {
        chosenClock = v
        clockFile.setText(v + "\n")
    }
    function setWeekStart(v) {
        chosenWeekStart = v
        weekStartFile.setText(v + "\n")
    }
    function setUnits(v) {
        chosenUnits = v
        unitsFile.setText(v + "\n")
    }
    FileView {
        id: clockFile
        path: root.dirName + "/clock"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.chosenClock = String(text()).trim()
        onLoadFailed: root.chosenClock = ""
    }
    FileView {
        id: weekStartFile
        path: root.dirName + "/week-start"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.chosenWeekStart = String(text()).trim()
        onLoadFailed: root.chosenWeekStart = ""
    }
    FileView {
        id: unitsFile
        path: root.dirName + "/units"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.chosenUnits = String(text()).trim()
        onLoadFailed: root.chosenUnits = ""
    }

    // Every translucent surface goes through this to honour reduced transparency.
    function material(pane, opaque) {
        return reduceTransparency ? opaque : pane
    }

    function stackColor(percent, normal) {
        if (percent < 0 || percent > 30)
            return normal
        return percent <= 15 ? coral : sunAmber
    }

    function blurZone(item) {
        return reduceTransparency ? null : item
    }

    // Per palette: [day, night], each with five base colours; the rest are derived.
    readonly property var palettes: ({
        "clear-sky": [["#F5FCFF", "#D8F3FF", "#9FE0FA", "#0094EA", "#041B2B"], ["#082234", "#051624", "#072234", "#35D0FF", "#F4FBFF"]],
        "lagoon":     [["#F7FFFF", "#DAF4F8", "#96DBE8", "#00B2D6", "#04202B"], ["#082432", "#051824", "#04121C", "#35D0EC", "#F0FDFF"]],
        "meadow":    [["#FDFFFB", "#E3F4FA", "#A8DCF0", "#6CBF1F", "#071E28"], ["#09242E", "#061922", "#05131A", "#8EDB3C", "#F2FCF5"]],
        "aurora":     [["#F8FFFD", "#DDF4F2", "#A2DAE0", "#14B8A0", "#05201E"], ["#072528", "#051822", "#05101E", "#4FE0B8", "#F0FDF9"]],
        "nebula":   [["#FCFBFF", "#E8ECFF", "#BECBF6", "#6F7DFF", "#101635"], ["#141736", "#0D1028", "#080B1E", "#A79BFF", "#F4F3FF"]]
    })
    // One of the above, or "wallpaper".
    property string palette: "clear-sky"
    function isPalette(n) {
        return n === "wallpaper" || Object.prototype.hasOwnProperty.call(palettes, n)
    }
    // The wallpaper palette of each mode, as palette/extract_palette.py wrote it.
    // Until it is read the last curated palette stays, or clear-sky if it fails.
    property var wallpaperPalettes: ({ day: null, night: null })
    readonly property var _dynamic: palette === "wallpaper" ? wallpaperPalettes[night ? "night" : "day"] : null
    property string _curated: "clear-sky"
    readonly property var _colourRoles: ["primary", "toggleOn", "secondaryGel", "onPrimary"]
    function readWallpaperPalette(text) {
        var next = { day: wallpaperPalettes.day, night: wallpaperPalettes.night }
        try {
            var data = JSON.parse(text)
            var base = [data.kvantum.up, data.kvantum.middle, data.kvantum.down, data.kvantum.accent, data.kvantum.ink]
            var colours = base.concat(data.orbStops, _colourRoles.map(k => data[k]))
            if (data.schema !== 1 || (data.mode !== "day" && data.mode !== "night")
                || !colours.every(c => /^#[0-9A-Fa-f]{6}$/.test(c)))
                throw new Error("unexpected content")
            data.base = base
            next[data.mode] = data
        } catch (e) {
            next = { day: null, night: null }
            if (palette === "wallpaper")
                _curated = "clear-sky"
        }
        wallpaperPalettes = next
    }

    // Colour roles of each palette, [day, night]. Only ruby (close, power off,
    // error), amber (brightness, lid mode, warnings) and amethyst (Do Not
    // Disturb) keep their own hue in every palette.
    readonly property var roles: ({
        "clear-sky": [{ primary: "#0094EA", toggleOn: "#0A7FD0", secondaryGel: "#0094EA" }, { primary: "#35D0FF", toggleOn: "#35D0FF", secondaryGel: "#35D0FF" }],
        "lagoon":    [{ primary: "#00B2D6", toggleOn: "#00849C", secondaryGel: "#00B2D6" }, { primary: "#35D0EC", toggleOn: "#2FD6D9", secondaryGel: "#35D0EC" }],
        "meadow":    [{ primary: "#6CBF1F", toggleOn: "#43850E", secondaryGel: "#6CBF1F" }, { primary: "#8EDB3C", toggleOn: "#8EDB3C", secondaryGel: "#8EDB3C" }],
        "aurora":    [{ primary: "#14B8A0", toggleOn: "#0B8673", secondaryGel: "#14B8A0" }, { primary: "#4FE0B8", toggleOn: "#4FE0B8", secondaryGel: "#4FE0B8" }],
        "nebula":    [{ primary: "#6F7DFF", toggleOn: "#6453E0", secondaryGel: "#6F7DFF" }, { primary: "#A79BFF", toggleOn: "#A78BFA", secondaryGel: "#A79BFF" }]
    })
    readonly property var _role: _dynamic || roles[_curated][night ? 1 : 0]
    readonly property color primary: _role.primary
    readonly property color toggleOn: _role.toggleOn
    readonly property color secondaryGel: _role.secondaryGel
    readonly property color selection: primary
    // Palette hue blended towards black or white, for tinted rims and gels.
    function tint(towards, amount, alpha) {
        return Qt.alpha(mix(aeroBlue, towards, amount), alpha)
    }

    property string bar: "capsule"
    readonly property int barTopMargin: bar === "capsule" ? 6 : 0
    readonly property int barSideMargin: bar === "capsule" ? 8 : 0
    readonly property int barHeight: bar === "edge" ? 33 : 34
    readonly property int barExclusive: bar === "capsule" ? 40 : 34
    readonly property var _p: _dynamic ? _dynamic.base : palettes[_curated][night ? 1 : 0]
    function mix(a, b, t) {
        var x = Qt.color(a), y = Qt.color(b)
        return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1)
    }

    // Glass clarity runs from 0 (most frosted) to 100 (clearest). Both ends keep
    // text and control borders above the WCAG AA ratios.
    readonly property real clearOpacity: 0.50
    readonly property real frostedOpacity: 0.90
    property int glassClarity: 100
    readonly property real waterOpacity: frostedOpacity - (frostedOpacity - clearOpacity) * glassClarity / 100
    function showGlassClarity(v) {
        glassClarity = Math.round(Math.max(0, Math.min(100, v)))
    }
    function setGlassClarity(v) {
        showGlassClarity(v)
        opacityFile.setText(glassClarity + "\n")
    }
    function ratio(v) { return Math.min(1, v * waterOpacity / 0.50) }
    readonly property real barOpacity: ratio(night ? 0.60 : 0.58)
    readonly property real panelOpacity: ratio(night ? 0.58 : 0.50)
    readonly property real menuOpacity: ratio(night ? 0.66 : 0.64)
    readonly property real dockOpacity: ratio(night ? 0.70 : 0.68)

    readonly property color waterTop: _p[0]
    readonly property color waterMid: _p[1]
    readonly property color waterBottom: _p[2]
    readonly property real glassMidpoint: night ? 0.50 : 0.46

    readonly property color glassHairline: night ? "#8003101F" : tint("#000000", 0.45, 0.24)
    readonly property color glassBorder: night ? tint("#FFFFFF", 0.45, 0.68) : "#EBFFFFFF"

    readonly property color lensTop: material(night ? tint("#FFFFFF", 0.60, 0.10) : "#36FFFFFF", night ? tint("#FFFFFF", 0.20, 0.03) : "#36FFFFFF")
    readonly property color lensCut: material(night ? tint("#FFFFFF", 0.20, 0.03) : "#0EFFFFFF", night ? tint("#FFFFFF", 0.20, 0.02) : "#0EFFFFFF")
    readonly property color lensCaustic: Qt.alpha(aeroBlue, night ? 0.14 : 0.12)

    readonly property real lensStrength: material(night ? 0.45 : 1, night ? 0.15 : 1)

    readonly property color text: mix(_p[4], night ? "#FFFFFF" : "#000000", night ? 0.94 : 0.70)
    readonly property color dimmed: mix(text, waterMid, night ? 0.05 : 0.08)
    readonly property color aeroBlue: _p[3]
    readonly property color link: night ? mix(aeroBlue, "#FFFFFF", 0.84) : mix(aeroBlue, text, 0.88)
    readonly property color systemGlow: mix(aeroBlue, "#FFFFFF", 0.25)
    readonly property color glowIce: mix(aeroBlue, "#FFFFFF", 0.6)
    readonly property color indicator: link

    readonly property color sunAmber: night ? "#FFC442" : "#F09C14"
    readonly property color coral: night ? "#FF685C" : "#E64236"

    readonly property color coralText: night ? "#FFEAEE" : "#5A0A16"
    readonly property color amber: sunAmber

    readonly property color amberText: night ? "#FFEEBD" : "#402900"

    readonly property color kbdTop: night ? tint("#FFFFFF", 0.20, 0.32) : tint("#FFFFFF", 0.88, 0.92)
    readonly property color kbdMiddle: night ? tint("#000000", 0.30, 0.42) : tint("#FFFFFF", 0.80, 0.74)
    readonly property color kbdBottom: night ? tint("#000000", 0.55, 0.56) : tint("#FFFFFF", 0.74, 0.78)
    readonly property color kbdEnd: night ? tint("#000000", 0.20, 0.48) : tint("#FFFFFF", 0.78, 0.90)
    readonly property color keyBorder: night ? tint("#FFFFFF", 0.35, 0.38) : tint("#000000", 0.35, 0.26)
    readonly property color kbdShine: night ? tint("#FFFFFF", 0.68, 0.45) : "#FAFFFFFF"
    readonly property color kbdCaustic: Qt.alpha(aeroBlue, night ? 0.24 : 0.20)
    readonly property color tubeTop: night ? "#9E000810" : tint("#000000", 0.65, 0.18)
    readonly property color tubeBottom: night ? tint("#000000", 0.55, 0.45) : "#73FFFFFF"
    readonly property color tubeBorder: night ? tint("#FFFFFF", 0.20, 0.22) : tint("#000000", 0.55, 0.16)
    readonly property color tubeLip: night ? tint("#FFFFFF", 0.35, 0.18) : "#BFFFFFFF"
    readonly property color liquidMute: night ? "#66798A" : "#8FA3B4"
    readonly property color onOrb: "#FFFFFF"

    readonly property color glowWhite: "#FFFFFF"

    readonly property color strongGlow: "#D9FFFFFF"
    readonly property color knobShine: "#F0FFFFFF"
    readonly property color knobShadow: "#47000000"
    readonly property color shadowLane: "#73000814"
    readonly property color knobBorder: tint("#FFFFFF", 0.75, 0.70)
    readonly property color profileDropBorder: night ? tint("#FFFFFF", 0.45, 0.56) : glowWhite
    readonly property color profileDropGlow: "#B0FFFFFF"
    readonly property color tintGlow: night ? "#38FFFFFF" : "#66FFFFFF"

    readonly property color lockscreenBackdrop: night ? "#0A1828" : "#C9DCEB"
    readonly property color indicatorInk: "#0A1828"

    readonly property color barActive: night ? mix(aeroBlue, "#FFFFFF", 0.85) : mix(aeroBlue, text, 0.65)
    readonly property color barRest: night ? mix(aeroBlue, "#FFFFFF", 0.55) : controlBorder
    readonly property color barRim: night ? Qt.alpha(indicatorInk, 0.85) : Qt.alpha(glowWhite, 0.75)
    readonly property color initialDock: night ? "#0A2A42" : glowWhite
    readonly property color clipIcon: night ? mix(aeroBlue, "#000000", 0.82) : mix(aeroBlue, "#FFFFFF", 0.88)
    readonly property color strokeBolt: night ? "#061826" : "#0A2A42"

    readonly property color shadowBlack: "#000000"
    readonly property color domeTop: "#80FFFFFF"
    readonly property color domeBottom: "#1AFFFFFF"

    readonly property color gemLockDark: mix(aeroBlue, "#000000", 0.22)
    readonly property color gemLockBright: mix(aeroBlue, "#000000", 0.06)
    readonly property color gemLogOutDark: mix(aeroBlue, "#000000", 0.34)
    readonly property color gemLogOutBright: mix(aeroBlue, "#FFFFFF", 0.22)
    readonly property color gemSuspendDark: mix(aeroBlue, "#000000", 0.48)
    readonly property color gemSuspendBright: mix(aeroBlue, "#000000", 0.18)
    readonly property color gemRestartDark: "#C67208"
    readonly property color gemRestartBright: "#F4B438"
    readonly property color gemPowerOffDark: "#C82C28"
    readonly property color gemPowerOffBright: "#F26458"

    readonly property color amethyst: night ? "#B794FF" : "#8B5CE8"

    readonly property color orbAmethyst: "#7A4BDC"
    readonly property color orbAmber: "#C27400"

    // The shader darkens the rim, which keeps at least 3:1 against the bar.
    readonly property var paletteOrbs: ({
        "clear-sky": ["#0094EA", "#35D0FF"],
        "lagoon":     ["#00A9BE", "#2FE3E8"],
        "meadow":    ["#5CAD1A", "#8EDB3C"],
        "aurora":     ["#3CC9A4", "#8CF7D2"],
        "nebula":   ["#9A6CF2", "#B9A4FF"]
    })
    readonly property color orbNormal: _dynamic ? _dynamic.orbStops[0] : paletteOrbs[_curated][night ? 1 : 0]

    // Do Not Disturb moves away from amethyst when the palette is violet itself.
    readonly property bool _violet: orbNormal.hsvHue > 0.68 && orbNormal.hsvHue < 0.86
    readonly property color orbNoDisturb: !_violet ? orbAmethyst : (night ? "#7E2384" : "#4E1260")
    readonly property color orbDot: "#FFB020"
    readonly property color orbGlyphEdge: "#73061226"

    readonly property color tileInk: "#051E30"
    readonly property color tilePane: night ? "#1AFFFFFF" : "#8CFFFFFF"
    readonly property color tilePaneHovered: night ? "#2BFFFFFF" : "#BFFFFFFF"
    readonly property color tileBorder: night ? tint("#FFFFFF", 0.45, 0.25) : tint("#000000", 0.55, 0.20)

    readonly property color columnPane: night ? "#33FFFFFF" : "#8CFFFFFF"
    readonly property color columnPaneHovered: night ? "#59FFFFFF" : "#F2FFFFFF"
    readonly property color columnBorder: mix(aeroBlue, text, night ? 0.35 : 0.34)
    readonly property color columnGel: primary
    readonly property color columnGelBorder: mix(primary, text, night ? 0.10 : 0.34)
    readonly property color columnShine: Qt.alpha(primary, night ? 0.44 : 0.34)

    readonly property color dropPane: night ? "#17FFFFFF" : "#66FFFFFF"
    readonly property color dropBorder: night ? tint("#FFFFFF", 0.45, 0.24) : tint("#000000", 0.55, 0.18)
    readonly property color gelMinimizeDark: mix(aeroBlue, "#000000", 0.38)
    readonly property color gelMinimizeBright: gemLogOutBright
    readonly property color gelCloseDark: gemPowerOffDark
    readonly property color gelCloseBright: gemPowerOffBright

    readonly property color glassEdge: mix(aeroBlue, text, night ? 0.35 : 0.44)

    readonly property color hover: Qt.alpha(aeroBlue, 0.20)
    readonly property color pressed: Qt.alpha(aeroBlue, 0.32)

    readonly property int durTap: 100
    readonly property int durTone: 140
    readonly property int durShort: 180
    readonly property int durMedium: 240
    readonly property int durLong: 420
    readonly property int durScene: 800
    readonly property var curveExit: [0.23, 1, 0.32, 1, 1, 1]
    readonly property var curveMove: [0.77, 0, 0.175, 1, 1, 1]
    readonly property var curveBounce: [0.3, 1.18, 0.4, 1, 1, 1]

    readonly property int keyboardOpenDuration: durTone
    readonly property int keyboardCloseDuration: durTap
    readonly property real popupScale: 0.93
    readonly property real shiftPopup: 8
    readonly property real shiftKeyboard: 8

    readonly property int panelRadius: 30
    readonly property int menuRadius: 22
    readonly property int cardRadius: 16
    function capsule(boxHeight) { return boxHeight / 2 }

    readonly property real heroSize: letter(20)
    readonly property real bodySize: letter(13)
    readonly property real metaSize: letter(12)
    readonly property real eyebrowSize: letter(12)

    readonly property color divider: night ? Qt.alpha(glowIce, 0.12) : Qt.alpha(text, 0.11)
    readonly property color tooltip: night ? "#21FFFFFF" : Qt.alpha(text, 0.12)
    readonly property color hoverSoft: Qt.alpha(aeroBlue, night ? 0.14 : 0.12)
    readonly property color accentSoft: Qt.alpha(aeroBlue, night ? 0.18 : 0.16)
    readonly property color onToday: night ? waterMid : "#FFFFFF"
    readonly property color textOnAccent: _dynamic ? "#000000" : "#051E30"
    readonly property color shine: Qt.alpha(aeroBlue, night ? 0.42 : 0.34)

    readonly property color controlBorder: mix(text, waterMid, night ? 0.40 : 0.28)

    readonly property color focusRing: link
    readonly property real focusWidth: 2

    readonly property color lockscreenInk: night ? "#F2F8FF" : "#0A2A42"
    readonly property color lockscreenInkSoft: night ? "#C9DCEE" : "#2A4A62"

    readonly property color lockscreenDate: night ? lockscreenInk : lockscreenInkSoft
    readonly property color lockscreenName: night ? lockscreenInk : "#031726"
    readonly property color lockscreenTextShadow: night ? "#99000812" : "#B3FFFFFF"
    readonly property color lockscreenVeilClock: night ? "#B306101C" : "#B8FFFFFF"
    // The password field has to stand out on any wallpaper, so it brings its own
    // backing and an edge with at least 3:1 against it.
    readonly property color lockscreenField: night ? "#B3050E1A" : "#8CFFFFFF"
    readonly property color lockscreenFieldEdge: night ? "#A6CFE4F7" : "#A60A2A42"
    readonly property color lockscreenVeilTop: night ? "#4006101C" : "#33FFFFFF"
    readonly property color lockscreenVeilDate: night ? "#2406101C" : "#00FFFFFF"
    readonly property color lockscreenVeilCenter: night ? "#0006101C" : "#14FFFFFF"
    readonly property color lockscreenVeilBottom: night ? "#5906101C" : "#26FFFFFF"

    function strip() {
        var d = new Date()
        var h = d.getHours()
        if (h < 8)
            d = new Date(d.getFullYear(), d.getMonth(), d.getDate() - 1, 12)
        return Qt.formatDate(d, "yyyy-MM-dd") + (h >= 8 && h < 20 ? ":day" : ":night")
    }
    property string lastStrip: strip()

    function resync() {
        if (!sync.running)
            sync.running = true
    }

    signal folderList()
    Process {
        id: folderMaker
        command: [Paths.mkdir, "-p", root.dirName]
        onExited: {
            fileName.reload()
            motionFile.reload()
            transparencyFile.reload()
            shadersFile.reload()
            soundsFile.reload()
            hoverFile.reload()
            paletteFile.reload()
            dynamicFile.reload()
            opacityFile.reload()
            barFile.reload()
            animationsFile.reload()
            textScaleFile.reload()
            clockFile.reload()
            weekStartFile.reload()
            unitsFile.reload()
            dayWallpaperFile.reload()
            nightWallpaperFile.reload()
            root.folderList()
        }
    }
    Process {
        id: sync
        command: [Paths.lucentMode, "resync"]
        onExited: {
            fileName.reload()
            dynamicFile.reload()
        }
    }

    onReduceMotionChanged: afterSwitch.restart()
    onNoShadersChanged: afterSwitch.restart()
    onPaletteChanged: {
        if (palette !== "wallpaper")
            _curated = palette
        afterSwitch.restart()
    }
    Timer {
        id: afterSwitch
        interval: 300
        onTriggered: {
            if (sync.running)
                restart()
            else
                root.resync()
        }
    }
    Component.onCompleted: {
        folderMaker.running = true
        resync()
        scheduleBoundary()
    }
    Component.onDestruction: {
        boundaryTimer.stop()
        if (folderMaker.running) folderMaker.running = false
        if (sync.running) sync.running = false
    }

    // Saved mode if any; otherwise day from 08:00 to 20:00.
    function compute(val) {
        var m = String(val).trim()
        if (m === "day" || m === "light") return false
        if (m === "night" || m === "dark") return true
        var h = new Date().getHours()
        return !(h >= 8 && h < 20)
    }

    function asFlag(val) {
        var v = String(val).trim().toLowerCase()
        return !(v === "0" || v === "false" || v === "no" || v === "off")
    }

    function asFlagStrict(val) {
        var v = String(val).trim().toLowerCase()
        return v === "1" || v === "true"
    }

    FileView {
        id: fileName
        path: root.dirName + "/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.night = root.compute(text())
        onLoadFailed: root.night = root.compute("")
    }

    FileView {
        id: opacityFile
        path: root.dirName + "/glass-clarity"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var v = parseInt(String(text()).trim(), 10)
            root.glassClarity = v >= 0 && v <= 100 ? v : 100
        }
        onLoadFailed: root.glassClarity = 100
    }

    FileView {
        id: paletteFile
        path: root.dirName + "/palette"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var n = String(text()).trim().toLowerCase()
            root.palette = root.isPalette(n) ? n : "clear-sky"
        }
        onLoadFailed: root.palette = "clear-sky"
    }

    // Written by lucent-mode from the wallpaper of the current mode.
    FileView {
        id: dynamicFile
        path: root.dirName + "/dynamic-palette.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readWallpaperPalette(text())
        // Missing while lucent-mode is still making it is not a failure.
        onLoadFailed: {
            if (!sync.running && !afterSwitch.running)
                root.readWallpaperPalette("")
        }
    }

    FileView {
        id: barFile
        path: root.dirName + "/bar"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var b = String(text()).trim().toLowerCase()
            root.bar = (b === "capsule" || b === "edge" || b === "straight") ? b : "capsule"
        }
        onLoadFailed: root.bar = "capsule"
    }

    FileView {
        id: motionFile
        path: root.dirName + "/reduce-motion"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reduceMotion = root.asFlag(text())
        onLoadFailed: root.reduceMotion = false
    }

    function setReduceMotion(isActive) {
        reduceMotion = isActive
        motionFile.setText(isActive ? "1\n" : "0\n")
    }

    FileView {
        id: transparencyFile
        path: root.dirName + "/reduce-transparency"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.reduceTransparency = root.asFlag(text())
        onLoadFailed: root.reduceTransparency = false
    }
    function setReduceTransparency(isActive) {
        reduceTransparency = isActive
        transparencyFile.setText(isActive ? "1\n" : "0\n")
    }

    FileView {
        id: animationsFile
        path: root.dirName + "/no-window-animations"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.noWindowAnimations = root.asFlag(text())
        onLoadFailed: root.noWindowAnimations = false
    }
    function setWindowAnimations(isActive) {
        noWindowAnimations = !isActive
        Quickshell.execDetached([Paths.lucentMode, "animations", isActive ? "on" : "off"])
    }

    FileView {
        id: shadersFile
        path: root.dirName + "/no-shaders"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.noShaders = root.asFlag(text())
        onLoadFailed: root.noShaders = false
    }

    FileView {
        id: soundsFile
        path: root.dirName + "/no-sounds"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.noSounds = root.asFlag(text())
        onLoadFailed: root.noSounds = false
    }

    function setSounds(active) {
        noSounds = !active
        soundsFile.setText(active ? "0\n" : "1\n")
    }

    FileView {
        id: hoverFile
        path: root.dirName + "/no-hover"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.noHover = root.asFlag(text())
        onLoadFailed: root.noHover = false
    }

    function setDockHover(active) {
        noHover = !active
        hoverFile.setText(active ? "0\n" : "1\n")
    }

    function msUntilBoundary() {
        var nowTime = new Date()
        var h = nowTime.getHours()
        var goal
        if (h < 8)
            goal = new Date(nowTime.getFullYear(), nowTime.getMonth(), nowTime.getDate(), 8, 0, 2)
        else if (h < 20)
            goal = new Date(nowTime.getFullYear(), nowTime.getMonth(), nowTime.getDate(), 20, 0, 2)
        else
            goal = new Date(nowTime.getFullYear(), nowTime.getMonth(), nowTime.getDate() + 1, 8, 0, 2)
        return Math.max(10000, goal.getTime() - nowTime.getTime())
    }
    function scheduleBoundary() {
        boundaryTimer.interval = msUntilBoundary()
        boundaryTimer.restart()
    }

    function checkPeriod() {
        var f = root.strip()
        if (f !== root.lastStrip) {
            root.lastStrip = f
            root.resync()
        }
        root.scheduleBoundary()
    }
    Timer {
        id: boundaryTimer
        repeat: false
        onTriggered: root.checkPeriod()
    }
}
