pragma Singleton
import QtQuick
import Quickshell
import Lithic

// The colours: a dark frame and lit paper. The frame stays dark with a light
// theme too, so the text keeps its own light inks there; the paper follows the
// wallpaper, or is plain washi, or has a lantern behind.
Singleton {
    readonly property bool dark: Lithic.dark
    readonly property color ground: dark ? Qt.darker(Lithic.ground, 1.1) : "#100d0c"
    readonly property color card: dark ? Lithic.mix(ground, Lithic.field, 0.55) : "#1c1816"
    readonly property color field: dark ? Lithic.field : "#2a2522"
    readonly property color lift: dark ? Lithic.vein : "#4b433e"
    readonly property color fg: dark ? Lithic.fg : "#ede5dc"
    readonly property color fg2: dark ? Lithic.fg2 : "#d0c5ba"
    readonly property color fg3: dark ? Lithic.fg3 : "#988c81"
    readonly property color amber: dark ? Lithic.amber : "#f0a070"
    readonly property color sel: Prefs.s.paper === "washi" ? "#ecdcbc" : Prefs.s.paper === "lantern" ? "#ffb866" : dark ? Lithic.sel : "#ecdcbc"
    // the top of the paper, where more light comes through
    readonly property color glow: Qt.tint(sel, "#80fffaf2")
    readonly property color inkOnSel: "#1a1210"
    readonly property color inkOnSel2: Qt.alpha(inkOnSel, 0.72)
    readonly property string sans: Lithic.font.sans
    readonly property string mono: Lithic.font.mono
}
