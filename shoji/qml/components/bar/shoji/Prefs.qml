pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Shoji's settings. Ryoku Settings draws the page from data/settings/ and
// writes the values here; Shoji follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1

    // a duration at the reader's pace; 0 when the desktop asks for less motion
    function ms(value) { return Lithic.duration(value) * k; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/shoji/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            // what the paper is made of: "wall", "washi" or "lantern"
            property string paper: "wall"
            property string speed: "normal"
            property bool lattice: true
            property real soundGain: 160
            property bool showWeather: true
            property bool showMusic: true
            property bool showAi: true
            // the folder of the Claude account to read; empty lets the plugin pick
            property string claudeFolder: ""
            property bool showTsuba: true
            property bool showSystem: true
            property bool showGpu: true
            property bool showDisk: true
            property bool showNetwork: true
            property bool showBluetooth: true
            property bool showUpdates: true
            property bool showTray: true
        }
    }
}
