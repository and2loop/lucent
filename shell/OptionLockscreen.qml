// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: option

    property bool conceal: true

    function write(v) {
        conceal = v
        fileName.setText(v ? "1\n" : "0\n")
    }

    FileView {
        id: fileName
        path: Theme.dirName + "/lockscreen-no-cover"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: option.conceal = Theme.asFlag(text())
        onLoadFailed: error => option.conceal = error !== FileViewError.FileNotFound
    }
    Connections {
        target: Theme
        function onFolderList() {
            fileName.reload()
        }
    }
}
