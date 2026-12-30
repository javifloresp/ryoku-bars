pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Enban's settings. It follows the file as it changes.
Singleton {
    readonly property alias s: store
    readonly property real k: store.speed === "slow" ? 1.4 : store.speed === "fast" ? 0.7 : 1
    // the desktop asks for less motion
    readonly property bool calm: Lithic.duration(100) <= 0

    function ms(value) { return Lithic.duration(value) * k; }

    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/enban/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: store
            // "night" or "wall"
            property string ink: "wall"
            property string speed: "normal"
            property bool clock24: false
            // a touch past the end when it opens or travels
            property bool bounce: true
            property bool showApps: true
            // the record on the desktop: from the left edge, from the bar, and its size
            property real discX: 34
            property real discY: 34
            property real discSize: 150
            // the water that follows the sound at the sides of the dock
            property bool waves: true
        }
    }
}
