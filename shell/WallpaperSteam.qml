// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects

Item {
    id: root

    property bool night: Theme.night
    property bool animated: true
    readonly property bool useShader: !Theme.noShaders
    readonly property string picture: "file://" + (night ? Theme.nightPicture : Theme.dayPicture)
    property real progress: 1
    property real presence: 1

    Component.onCompleted: {
        if (!animated)
            return
        if (Theme.reduceMotion) {
            presence = 0
            dissolve.start()
        } else {
            progress = 0
            fog.start()
        }
    }
    NumberAnimation { id: fog; target: root; property: "progress"; to: 1; duration: Theme.durScene }
    NumberAnimation { id: dissolve; target: root; property: "presence"; to: 1; duration: Theme.durMedium }

    Image {
        id: crisp
        anchors.fill: parent
        source: root.picture
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: root.width
        asynchronous: false
    }

    Image {
        id: small
        width: Math.max(1, Math.round(root.width / 4))
        height: Math.max(1, Math.round(root.height / 4))
        source: root.picture
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: width
        asynchronous: false
        visible: false
    }
    MultiEffect {
        id: blurry
        width: small.width
        height: small.height
        source: small
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 32
        blur: 1
        saturation: 0.08
        visible: false
    }
    ShaderEffectSource { id: crispTexture; sourceItem: root.useShader ? crisp : null; visible: false }
    ShaderEffectSource { id: blurryTexture; sourceItem: root.useShader ? blurry : null; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: root.useShader
        opacity: root.presence
        property var crisp: crispTexture
        property var blurry: blurryTexture
        property real progress: root.progress
        property real night: root.night ? 1 : 0
        property size sizePx: Qt.size(width, height)
        fragmentShader: "shaders/steam.frag.qsb"
    }

    MultiEffect {
        anchors.fill: parent
        visible: !root.useShader
        opacity: root.presence
        source: crisp
        autoPaddingEnabled: false
        blurEnabled: !root.useShader
        blurMax: 48
        blur: 0.38
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.lockscreenVeilTop }
            GradientStop { position: 0.34; color: Theme.lockscreenVeilDate }
            GradientStop { position: 0.5; color: Theme.lockscreenVeilCenter }
            GradientStop { position: 0.7; color: "transparent" }
            GradientStop { position: 1.0; color: Theme.lockscreenVeilBottom }
        }
    }
}
