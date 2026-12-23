pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Ryoku.Ui.Singletons
import Lithic

// Kizami's settings. Ryoku Settings draws the page from data/settings/ and
// writes the values here; Kizami follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1
    readonly property color paper: Lithic.alpha(Lithic.ground, Math.max(0.5, Math.min(1, store.opacity / 100)))

    readonly property bool gloss: store.gloss && UiPreferences.showJapaneseGloss !== false

    // a duration at the reader's pace; 0 when the desktop asks for less motion
    function ms(value) { return Lithic.duration(value) * k; }

    // where the modules stand, as their keys in order; two empty strings restore it
    function arrange(left, right) {
        store.leftOrder = left;
        store.rightOrder = right;
        disk.writeAdapter();
    }
    function finish() {
        store.arranging = false;
        disk.writeAdapter();
    }

    FileView {
        id: disk
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/kizami/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            property real width: 1600
            property real topGap: 6
            property real opacity: 100
            property string speed: "normal"
            property string leftOrder: ""
            property string rightOrder: ""
            property bool arranging: false
            property bool gloss: true
            property bool soundRuler: true
            property real soundGain: 160
            property bool showSeconds: true
            property bool showWeather: true
            property bool showMusic: true
            property bool showAi: true
            // the folder of the Claude account to read; empty lets the plugin pick
            property string claudeFolder: ""
            property bool showTsuba: true
            property bool showSystem: true
            property bool showGpu: true
            property bool showDisk: true
            property bool showBluetooth: true
            property bool showUpdates: true
            property bool showTray: true
        }
    }
}
