pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Waku's settings. Ryoku Settings draws the page from data/settings/ and
// writes the values here; Waku follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1

    // everything comes in quickly and settles slowly, and leaves faster
    readonly property var arrive: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var depart: [0.3, 0, 0.8, 0.15, 1, 1]

    // a duration at the reader's pace; 0 when the desktop asks for less motion
    function ms(value) { return Lithic.duration(value) * k; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/waku/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            // "night" or "wall"
            property string ink: "wall"
            property string speed: "normal"
            property real barWidth: 48
            property real border: 8
            property real corner: 18
            property bool clock24: false
            property bool showApps: true
            property bool showTitle: true
            property bool hoverTop: true
            property bool showMusic: true
            property bool showTsuba: true
            property bool showAi: true
            property bool showSystem: true
            // the folder of the Claude account to read; empty lets the plugin pick
            property string claudeFolder: ""
            property bool showTray: false
            property bool showNetwork: true
            property bool showBluetooth: true
            property bool showBattery: true
        }
    }
}
