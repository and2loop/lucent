// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: faceIcon

    property color base: Theme.aeroBlue
    property bool isOn: false
    property bool isHovered: false
    property bool sunken: false
    property bool flat: false
    function glow(t) { return Theme.mix(base, Theme.glowWhite, t) }
    function shadowTint(t) { return Theme.mix(base, Theme.shadowBlack, t) }
    property color edge: Theme.night
        ? (isOn ? Qt.alpha(glow(0.75), 0.72) : (sunken ? Qt.alpha(glow(0.6), 0.5) : Qt.alpha(glow(0.65), isHovered ? 0.52 : 0.34)))
        : (isOn ? Qt.alpha(Theme.glowWhite, 0.72) : (sunken ? shadowTint(0.45) : (isHovered ? shadowTint(0.32) : Qt.alpha(shadowTint(0.45), 0.28))))

    function tone(rest, over, pressed, inert) {
        return flat ? inert : (sunken ? pressed : (isHovered ? over : rest))
    }

    component Stopped: GradientStop {
        Behavior on color {
            enabled: !Theme.reduceMotion
            ColorAnimation { duration: Theme.durTap }
        }
    }

    antialiasing: true
    border.width: 1
    border.color: edge
    gradient: Gradient {
        Stopped {
            position: 0.0
            color: faceIcon.isOn
                ? faceIcon.tone(faceIcon.glow(0.44), faceIcon.glow(0.54), faceIcon.shadowTint(0.18), faceIcon.glow(0.62))
                : (Theme.night ? faceIcon.tone(Qt.alpha(faceIcon.glow(0.62), 0.28), Qt.alpha(faceIcon.glow(0.68), 0.38), Qt.alpha(faceIcon.shadowTint(0.1), 0.36), Qt.alpha(faceIcon.glow(0.3), 0.16))
                              : faceIcon.tone(Qt.alpha(Theme.glowWhite, 0.92), Theme.glowWhite, faceIcon.glow(0.62), Qt.alpha(faceIcon.glow(0.88), 0.6)))
        }
        Stopped {
            position: 0.48
            color: faceIcon.isOn
                ? faceIcon.tone(faceIcon.glow(0.14), faceIcon.glow(0.24), faceIcon.shadowTint(0.22), faceIcon.glow(0.45))
                : (Theme.night ? faceIcon.tone(Qt.alpha(faceIcon.shadowTint(0.28), 0.40), Qt.alpha(faceIcon.shadowTint(0.16), 0.46), Qt.alpha(faceIcon.shadowTint(0.45), 0.52), Qt.alpha(faceIcon.shadowTint(0.35), 0.24))
                              : faceIcon.tone(Qt.alpha(faceIcon.glow(0.84), 0.76), Qt.alpha(faceIcon.glow(0.76), 0.84), faceIcon.glow(0.54), Qt.alpha(faceIcon.glow(0.88), 0.55)))
        }
        Stopped {
            position: 0.52
            color: faceIcon.isOn
                ? faceIcon.tone(faceIcon.base, faceIcon.glow(0.08), faceIcon.shadowTint(0.14), faceIcon.glow(0.40))
                : (Theme.night ? faceIcon.tone(Qt.alpha(faceIcon.shadowTint(0.48), 0.54), Qt.alpha(faceIcon.shadowTint(0.38), 0.58), Qt.alpha(faceIcon.shadowTint(0.56), 0.62), Qt.alpha(faceIcon.shadowTint(0.45), 0.28))
                              : faceIcon.tone(Qt.alpha(faceIcon.glow(0.68), 0.80), Qt.alpha(faceIcon.glow(0.60), 0.88), faceIcon.glow(0.48), Qt.alpha(faceIcon.glow(0.86), 0.55)))
        }
        Stopped {
            position: 1.0
            color: faceIcon.isOn
                ? faceIcon.tone(faceIcon.glow(0.26), faceIcon.glow(0.36), faceIcon.glow(0.06), faceIcon.glow(0.50))
                : (Theme.night ? faceIcon.tone(Qt.alpha(faceIcon.shadowTint(0.24), 0.44), Qt.alpha(faceIcon.shadowTint(0.14), 0.50), Qt.alpha(faceIcon.shadowTint(0.32), 0.54), Qt.alpha(faceIcon.shadowTint(0.35), 0.22))
                              : faceIcon.tone(Qt.alpha(faceIcon.glow(0.84), 0.90), Qt.alpha(faceIcon.glow(0.90), 0.96), faceIcon.glow(0.68), Qt.alpha(faceIcon.glow(0.90), 0.58)))
        }
    }

    readonly property real _r: Math.min(faceIcon.radius, faceIcon.width / 2, faceIcon.height / 2)
    readonly property real _topMargin: _r > 1.5 ? Math.ceil(_r - Math.sqrt(Math.max(0, _r * _r - (_r - 1.5) * (_r - 1.5)))) + 1 : 2
    readonly property real _bottomMargin: _r > 2.5 ? Math.ceil(_r - Math.sqrt(Math.max(0, _r * _r - (_r - 2.5) * (_r - 2.5)))) + 2 : 3

    Rectangle {
        visible: !faceIcon.flat
        x: faceIcon._topMargin
        y: 1
        width: Math.max(0, faceIcon.width - 2 * x)
        height: 1
        radius: 0.5
        opacity: faceIcon.sunken ? 0.25 : 1
        color: Theme.night && faceIcon.isOn ? Theme.strongGlow : Theme.kbdShine
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durTap }
        }
    }

    Rectangle {
        visible: !faceIcon.flat && !faceIcon.sunken
        x: faceIcon._bottomMargin
        y: faceIcon.height - 2.5
        width: Math.max(0, faceIcon.width - 2 * x)
        height: 1.5
        radius: 0.75
        color: faceIcon.isOn ? Qt.alpha(faceIcon.glow(0.82), 0.65) : (Theme.night ? Qt.alpha(faceIcon.glow(0.6), 0.26) : Qt.alpha(faceIcon.base, 0.22))
    }
}
