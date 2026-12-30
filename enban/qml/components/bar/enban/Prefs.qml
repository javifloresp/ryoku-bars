pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Lithic

// Enban's settings. It follows the file as it changes; what the file does not say,
// or says wrong, is as it comes.
Singleton {
    id: root
    readonly property QtObject s: QtObject {
        // "night" or "wall"
        property string ink: root.said("ink", "wall")
        property string speed: root.said("speed", "normal")
        // how much ground the bar has: 0 none, 100 solid
        property real barOpacity: root.within(root.said("barOpacity", 40), 0, 100)
        property bool clock24: root.said("clock24", false)
        // a touch past the end when it opens or travels
        property bool bounce: root.said("bounce", true)
        property bool showApps: root.said("showApps", true)
        // the record on the desktop: from the left edge, from the bar, and its size,
        // kept where it fits
        property real discSize: root.within(root.said("discSize", 150), 90, 220)
        property real discX: root.within(root.said("discX", 34), root.rays, root.wide - discSize - root.rays)
        property real discY: root.within(root.said("discY", 34), root.rays, root.tall - discSize - root.rays)
        // the water that follows the sound at the sides of the dock
        property bool waves: root.said("waves", true)
        // what the bar shows at the right
        property bool showSystem: root.said("showSystem", true)
        property bool showAi: root.said("showAi", true)
        property bool showTsuba: root.said("showTsuba", true)
        property bool showWeather: root.said("showWeather", true)
        property bool showNetwork: root.said("showNetwork", true)
        property bool showBluetooth: root.said("showBluetooth", true)
        property bool showWalls: root.said("showWalls", true)
        property bool showPower: root.said("showPower", true)
        // the folder of the Claude account to read; empty lets the plugin pick
        property string claudeFolder: root.said("claudeFolder", "")
    }
    readonly property real k: s.speed === "slow" ? 1.4 : s.speed === "fast" ? 0.7 : 1
    // the desktop asks for less motion
    readonly property bool calm: Lithic.duration(100) <= 0

    // what the longest ray takes around the record
    readonly property real rays: Math.ceil(s.discSize * 26 / 168)
    // The room for the record on the smallest screen, under the bar. Past 725 the
    // surface that carries it to the window would cut it as it bounces.
    readonly property var screens: Array.from(Quickshell.screens).filter(s => s.width > 0)
    readonly property real wide: Math.min(...screens.map(s => s.width))
    readonly property real tall: Math.min(725, ...screens.map(s => s.height - 40))

    function ms(value) { return Lithic.duration(value) * k; }
    function within(value, least, most) { return Math.max(least, Math.min(most, value)); }
    function said(key, normal) { return typeof file[key] === typeof normal ? file[key] : normal; }

    property var file: ({})
    FileView {
        path: Quickshell.env("HOME") + "/.config/ryoku/subshells/enban/settings.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoadFailed: root.file = {}
        // half written, it waits for the rest
        onLoaded: {
            try {
                root.file = JSON.parse(text()) || {};
            } catch (e) {}
        }
    }
}
