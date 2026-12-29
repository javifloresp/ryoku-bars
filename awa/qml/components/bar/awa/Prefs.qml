pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Awa's settings. Ryoku Settings draws the page from data/settings/ and writes
// the values here; Awa follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1
    // the desktop asks for less motion
    readonly property bool calm: Lithic.duration(100) <= 0

    function ms(value) { return Lithic.duration(value) * k; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/awa/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        // a file that is not there cannot be watched: without this, the first change
        // made in Ryoku Settings would wait for the next start
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) setText("{}\n"); }
        adapter: JsonAdapter {
            id: store
            // "night" or "wall"
            property string ink: "wall"
            property string speed: "normal"
            // from the edge of the screen to the pills, and how tall they are
            property real gap: 6
            property real pillHeight: 38
            property bool clock24: false
            // a touch past the end when it opens or changes
            property bool bounce: true
            property bool showApps: true
            property bool showMusic: true
            // the cover in the pill turns while it plays, and where the drops of the
            // bass go: "sides", "down" or "off"
            property bool spin: true
            property string lava: "sides"
            property bool showSystem: true
            property bool showAi: true
            property bool showTsuba: true
            property bool showWeather: true
            property bool showNetwork: true
            property bool showBluetooth: true
            // the folder of the Claude account to read; empty lets the plugin pick
            property string claudeFolder: ""
        }
    }
}
