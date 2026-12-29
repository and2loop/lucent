// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Text {
    property string kindName: "body"
    property bool mono: false

    color: kindName === "meta" || kindName === "eyebrow" ? Theme.dimmed : Theme.text
    font.family: mono ? Paths.fontMono : Paths.fontName
    font.pixelSize: kindName === "hero" ? Theme.heroSize : (kindName === "meta" ? Theme.metaSize : (kindName === "eyebrow" ? Theme.eyebrowSize : Theme.bodySize))
    font.weight: kindName === "hero" || kindName === "eyebrow" ? Font.Bold : (kindName === "meta" ? Font.Normal : Font.DemiBold)
    font.capitalization: kindName === "eyebrow" ? Font.AllUppercase : Font.MixedCase
    font.letterSpacing: kindName === "eyebrow" ? Theme.eyebrowSize * 0.06 : (kindName === "hero" ? -Theme.heroSize * 0.02 : 0)
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
