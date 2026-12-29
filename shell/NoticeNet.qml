// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Label {
    x: 9
    width: parent ? parent.width - 18 : 0
    kindName: "meta"
    color: Theme.coralText
    wrapMode: Text.Wrap
    Accessible.role: Accessible.AlertMessage
    Accessible.name: text
}
