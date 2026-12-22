pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import shell.services as Ryoku

// Nami's settings. Ryoku Settings draws the page from data/settings/ and
// writes the values here; Nami follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real alpha: Math.max(0.3, Math.min(1, store.opacity / 100))
    // the islands and panels, and the cards inside a panel
    readonly property color paper: Qt.alpha(Ryoku.Theme.surface, alpha)
    readonly property color card: Qt.alpha(Ryoku.Theme.surfaceContainerHigh, alpha)

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/nami/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            property real islandHeight: 34
            property real islandRadius: 14
            property real flare: 12
            property real edgeGap: 6
            property real opacity: 100
            property real panelPad: 12
            property real panelGap: 4
            property real panelRadius: 22
            property string speed: "normal"
            property bool bounce: true
            property bool showDate: true
            property bool showMusic: true
            property bool showAi: true
            property bool showSystem: true
            property bool showTray: true
            property bool showGpu: true
            property bool showDisk: true
            property string diskBar: "all"
            property bool showWeather: true
            property bool showBluetooth: true
            property bool showUpdates: true
            property bool islandBars: true
            property bool panelWave: true
            property bool gapBars: true
            property real gapHeight: 32
            property real gapGain: 180
            property real gapOpacity: 85
            property string gapColor: "auto"
            property string vizResponse: "normal"
        }
    }
}
