pragma Singleton
import QtQuick
import Quickshell
import Lithic

// The colours: the wallpaper's, with the island tinted by its main one, or a
// deep night blue with a periwinkle light.
// The island stays dark with a light theme too.
Singleton {
    readonly property bool wall: Prefs.s.ink === "wall" && Lithic.dark
    readonly property color ground: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.13) : "#1a1b26"
    readonly property color field: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.25) : "#262838"
    readonly property color card: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.19) : "#20222f"
    // what is chosen or on
    readonly property color tint: Qt.tint(ground, Qt.alpha(sel, 0.2))
    readonly property color lift: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.36) : "#3b3f5c"
    readonly property color fg: wall ? Lithic.fg : "#d5daf0"
    readonly property color fg2: wall ? Lithic.fg2 : "#b4bbdb"
    readonly property color fg3: wall ? Lithic.mix(Lithic.ground, Lithic.fg, 0.62) : "#8289ad"
    readonly property color sel: wall ? Lithic.sel : "#9db4ff"
    readonly property color amber: wall ? Lithic.amber : "#f09a6a"
    readonly property color inkOnSel: "#14151f"
    readonly property string sans: Lithic.font.sans
    readonly property string mono: Lithic.font.mono
}
