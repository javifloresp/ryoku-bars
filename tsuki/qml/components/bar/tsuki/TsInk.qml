pragma Singleton
import QtQuick
import Quickshell
import Lithic

// The colours. The hole and its islands are always near black, so with a light
// theme the text keeps its own light inks; the disc follows the wallpaper, or
// burns, or stays pale like the moon.
Singleton {
    readonly property bool dark: Lithic.dark
    readonly property color ground: dark ? Qt.darker(Lithic.ground, 1.15) : "#0b0a0b"
    readonly property color field: dark ? Lithic.field : "#262326"
    readonly property color lift: dark ? Lithic.vein : "#48434a"
    readonly property color fg: dark ? Lithic.fg : "#ece6ea"
    readonly property color fg2: dark ? Lithic.fg2 : "#cfc6cc"
    readonly property color fg3: dark ? Lithic.fg3 : "#978e95"
    readonly property color amber: dark ? Lithic.amber : "#f0a070"
    readonly property color sel: Prefs.s.disk === "fire" ? "#ffb069" : Prefs.s.disk === "moon" ? "#dcdfe8" : dark ? Lithic.sel : "#e8d9df"
    readonly property color inkOnSel: "#17100f"
    readonly property string sans: Lithic.font.sans
}
