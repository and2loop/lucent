// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: bubble

    required property Item card
    required property real t

    property point place: Qt.point(0, 0)
    readonly property point margin: Qt.point(-44, -46)
    Component.onCompleted: place = card.mapToItem(parent, 0, 0)

    x: place.x + margin.x
    y: place.y + margin.y
    width: 260
    height: 240
    visible: t < Theme.durLong

    ShaderEffectSource {
        id: texture
        sourceItem: bubble.card
        hideSource: true
        visible: false
    }
    ShaderEffect {
        anchors.fill: parent
        property var photo: texture
        readonly property real p: Math.max(0, Math.min(1, bubble.t / Theme.durLong))
        readonly property real night: Theme.night ? 1 : 0
        readonly property size sizePx: Qt.size(width, height)
        readonly property point origin: bubble.margin
        fragmentShader: "shaders/bubble.frag.qsb"
    }
}
