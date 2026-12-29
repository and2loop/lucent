// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

// Default avatar: a geometric glass figure tinted by the active palette.
Rectangle {
    id: root

    radius: width / 2
    gradient: Gradient {
        GradientStop { position: 0; color: Theme.mix(Theme.aeroBlue, Theme.glowWhite, 0.45) }
        GradientStop { position: 1; color: Theme.mix(Theme.aeroBlue, Theme.shadowBlack, 0.3) }
    }

    Rectangle {
        width: root.width * 0.36
        height: width
        radius: width / 2
        x: (root.width - width) / 2
        y: root.height * 0.18
        color: Qt.alpha(Theme.glowWhite, 0.92)
    }
    Rectangle {
        width: root.width * 0.58
        height: root.height * 0.27
        x: (root.width - width) / 2
        y: root.height * 0.58
        topLeftRadius: height
        topRightRadius: height
        bottomLeftRadius: height * 0.35
        bottomRightRadius: height * 0.35
        color: Qt.alpha(Theme.glowWhite, 0.85)
    }
    // Gloss on the upper half.
    Rectangle {
        width: root.width * 0.74
        height: root.height * 0.4
        x: (root.width - width) / 2
        y: root.height * 0.04
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.glowWhite, 0.55) }
            GradientStop { position: 1; color: Qt.alpha(Theme.glowWhite, 0) }
        }
    }
}
