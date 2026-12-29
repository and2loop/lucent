// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: mosaic

    property string glyph: ""
    property string heading: ""
    property string detailText: ""
    property bool isActive: false
    property bool available: true
    property color tone: Theme.aeroBlue
    property string subview: ""
    signal pressed
    signal showDetail

    readonly property color ink: isActive ? Theme.tileInk : Theme.text
    function gel(t) { return Theme.mix(tone, Theme.glowWhite, t) }

    implicitHeight: 82
    activeFocusOnTab: available
    Keys.onReturnPressed: if (available) mosaic.pressed()
    Keys.onEnterPressed: if (available) mosaic.pressed()
    Keys.onSpacePressed: if (available) mosaic.pressed()
    Accessible.role: Accessible.CheckBox
    Accessible.name: heading
    Accessible.description: detailText
    Accessible.checkable: true
    Accessible.checked: isActive
    Accessible.focusable: available
    Accessible.onToggleAction: if (available) mosaic.pressed()
    Accessible.onPressAction: if (available) mosaic.pressed()

    Item {
        id: faceIcon
        anchors.fill: parent
        scale: area.pressed && !Theme.reduceMotion ? 0.97 : 1
        Behavior on scale {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveBounce }
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.cardRadius
            color: area.containsMouse || mosaic.activeFocus ? Theme.tilePaneHovered : Theme.tilePane
            border.width: 1
            border.color: Theme.tileBorder
            visible: !mosaic.isActive
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.cardRadius
            visible: mosaic.isActive
            border.width: 1
            border.color: Theme.mix(mosaic.tone, Theme.shadowBlack, 0.28)
            gradient: Gradient {
                GradientStop { position: 0.0; color: mosaic.gel(area.containsMouse ? 0.72 : 0.62) }
                GradientStop { position: 0.48; color: mosaic.gel(area.containsMouse ? 0.56 : 0.46) }
                GradientStop { position: 0.52; color: mosaic.gel(area.containsMouse ? 0.42 : 0.30) }
                GradientStop { position: 1.0; color: mosaic.gel(area.containsMouse ? 0.56 : 0.46) }
            }
        }

        Rectangle {
            x: Theme.cardRadius - 4
            y: 1
            width: parent.width - 2 * x
            height: 1
            radius: 0.5
            color: mosaic.isActive ? Theme.strongGlow : Theme.glassBorder
        }

        IcoGlyph {
            x: 11
            y: 11
            width: 18
            height: 18
            kindName: mosaic.glyph
            thickness: 1.9
            color: mosaic.ink
        }
        Column {
            x: 11
            width: parent.width - 22
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 9
            spacing: 1
            Label {
                width: parent.width
                text: mosaic.heading
                color: mosaic.ink
                font.weight: Font.Bold
            }
            Label {
                width: parent.width
                kindName: "meta"
                text: mosaic.detailText
                color: mosaic.ink
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: mosaic.available
        hoverEnabled: true
        cursorShape: mosaic.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            Sounds.playSound("toggle")
            mosaic.pressed()
        }
    }
    ButtonRound {
        visible: mosaic.subview !== ""
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 7
        kindName: "chevronRight"
        label: mosaic.subview
        ink: mosaic.ink
        wallpaper: mosaic.isActive ? Theme.domeTop : Theme.tilePane
        wallpaperHovered: mosaic.isActive ? Theme.knobShine : Theme.tilePaneHovered
        edgeLine: mosaic.isActive ? Theme.mix(mosaic.tone, Theme.shadowBlack, 0.20) : Theme.tileBorder
        onPressed: mosaic.showDetail()
    }
    FocusRing {
        display: mosaic.activeFocus
        cornerRadius: Theme.cardRadius
    }
}
