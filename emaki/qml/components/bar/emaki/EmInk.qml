pragma Singleton
import QtQuick
import Quickshell
import Lithic

// The paper, the ink and the one seal. Everything written on the sheet takes
// its colour from here; the fire keeps its own.
Singleton {
    readonly property bool light: Prefs.s.paper === "light"
    readonly property bool wall: Prefs.s.paper === "wall"
    readonly property color paper: light ? "#d9d1c6" : wall ? Qt.darker(Lithic.ground, 1.1) : "#0c0b0b"
    readonly property color ink: light ? "#15110f" : wall ? Lithic.fg : "#e6dfd3"
    readonly property color soft: light ? "#5f574f" : wall ? Lithic.fg3 : "#978f84"
    readonly property color seal: light ? "#8e1f1c" : wall ? Lithic.gold : "#c0392f"
    readonly property color alarm: light ? "#a3360c" : "#f0803c"
    readonly property color line: Qt.alpha(soft, 0.38)

    readonly property string mincho: "Noto Serif CJK JP"
    readonly property string brush: yuji.status === FontLoader.Ready ? yuji.name : mincho
    FontLoader { id: yuji; source: "yuji-boku.ttf" }

    function numeral(n) {
        const d = "〇一二三四五六七八九十";
        return n <= 10 ? d[n] : n < 20 ? "十" + d[n - 10] : String(n);
    }
}
