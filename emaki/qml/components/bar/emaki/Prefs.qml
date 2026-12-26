pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Emaki's settings. Ryoku Settings draws the page from data/settings/ and
// writes the values here; Emaki follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1

    // a duration at the reader's pace; 0 when the desktop asks for less motion
    function ms(value) { return Lithic.duration(value) * k; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/emaki/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            property string paper: "burnt"
            // the sheet reaches both sides of the screen
            property bool wide: false
            property string speed: "normal"
            property bool fire: true
            // the notices and the volume burn, whatever the bar does
            property bool noticeFire: true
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
