pragma Singleton
import QtQuick
import Quickshell
import Lithic

// The colours: the wallpaper's, with the bar tinted by its main one, or a
// deep night blue with a periwinkle light.
// It stays dark with a light theme too. With another wallpaper they go from one to
// the next instead of jumping.
Singleton {
    component Turn: ColorAnimation { duration: Prefs.ms(600); easing.type: Easing.InOutQuad }
    readonly property bool wall: Prefs.s.ink === "wall" && Lithic.dark
    property color ground: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.13) : "#1a1b26"
    property color field: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.25) : "#262838"
    property color card: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.19) : "#20222f"
    // what is chosen or on
    readonly property color tint: Qt.tint(ground, Qt.alpha(sel, 0.2))
    property color lift: wall ? Lithic.mix(Lithic.ground, Lithic.sel, 0.36) : "#3b3f5c"
    property color fg: wall ? Lithic.fg : "#d5daf0"
    property color fg2: wall ? Lithic.fg2 : "#b4bbdb"
    property color fg3: wall ? Lithic.mix(Lithic.ground, Lithic.fg, 0.62) : "#8289ad"
    property color sel: wall ? Lithic.sel : "#9db4ff"
    property color amber: wall ? Lithic.amber : "#f09a6a"
    readonly property color inkOnSel: "#14151f"
    readonly property string sans: Lithic.font.sans
    readonly property string mono: Lithic.font.mono
    Behavior on ground { Turn {} }
    Behavior on field { Turn {} }
    Behavior on card { Turn {} }
    Behavior on lift { Turn {} }
    Behavior on fg { Turn {} }
    Behavior on fg2 { Turn {} }
    Behavior on fg3 { Turn {} }
    Behavior on sel { Turn {} }
    Behavior on amber { Turn {} }
}
