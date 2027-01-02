import QtQuick

// One window of the frame at a time.
QtObject {
    id: root
    required property var board
    required property var center
    required property var seek
    required property var tune
    required property var exit
    readonly property bool shown: board.shown || center.shown || seek.shown || tune.shown || exit.shown
    // the press outside is only listened to once the window has stopped, so the
    // big surface that hears it does not come in the middle of the movement
    property bool listening: false
    readonly property Timer calm: Timer { interval: Prefs.ms(420) + 60; running: root.shown; onTriggered: root.listening = true }
    onShownChanged: if (!shown) listening = false
    function close() { board.close(); center.close(); seek.close(); tune.close(); exit.close(); }
    function panel(key) { if (key === "center") center.toggle(); else if (key === "power") exit.toggle(); else if (["dash", "music", "perf", "weather"].includes(key)) tune.show(key, false); else board.toggle(key); }
    readonly property Connections a: Connections {
        target: root.board
        function onOpened() { root.center.close(); root.seek.close(); root.tune.close(); root.exit.close(); }
        function onAsked(side) { root.panel(side); }
    }
    readonly property Connections b: Connections {
        target: root.center
        function onOpened() { root.board.close(); root.seek.close(); root.tune.close(); root.exit.close(); }
    }
    readonly property Connections c: Connections {
        target: root.seek
        function onOpened() { root.board.close(); root.center.close(); root.tune.close(); root.exit.close(); }
    }
    readonly property Connections d: Connections {
        target: root.tune
        function onOpened() { root.board.close(); root.center.close(); root.seek.close(); root.exit.close(); }
    }
    readonly property Connections e: Connections {
        target: root.exit
        function onOpened() { root.board.close(); root.center.close(); root.seek.close(); root.tune.close(); }
    }
}
