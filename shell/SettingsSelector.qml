// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Selector {
    id: s

    property var vals: []
    property var val
    signal pick(var v)

    TextMetrics {
        id: measure
        font.family: Paths.fontName
        font.pixelSize: Theme.bodySize
        font.weight: Font.Bold
        text: s.options.reduce((a, b) => String(b).length > a.length ? String(b) : a, "")
    }
    width: options.length * Math.ceil(measure.advanceWidth + 26) + 6
    current: vals.indexOf(val)
    onChoose: i => s.pick(s.vals[i])
}
