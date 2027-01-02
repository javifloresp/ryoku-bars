import QtQuick

// The launcher's window, which rises from the bottom of the frame.
Item {
    id: root
    property string screenName: ""
    property string popup: ""
    property bool shown: false
    readonly property bool finding: shown
    readonly property Item box: sheet.box
    signal opened()
    width: 640
    height: 480 + Prefs.s.border
    onFindingChanged: if (!finding) WkFind.left(root.screenName)
    function find() {
        gone.stop();
        root.opened();
        root.popup = "find";
        finder.start();
        ready.restart();
    }
    function close() {
        if (root.popup === "" || gone.running)
            return;
        // closed before it started to move
        if (ready.running) {
            ready.stop();
            WkFind.left(root.screenName);
        }
        root.shown = false;
        gone.restart();
    }
    Timer { id: ready; interval: 24; onTriggered: root.shown = true }
    Timer { id: gone; interval: Prefs.ms(200) + 30; onTriggered: root.popup = "" }
    Component.onCompleted: WkFind.sign(root.screenName, root)
    Component.onDestruction: if (WkFind.boards[root.screenName] === root) WkFind.sign(root.screenName, null)

    Sheet {
        id: sheet
        width: parent.width
        height: parent.height - Prefs.s.border
        edge: "bottom"
        shown: root.shown
        morph: root.shown
        wide: 580
        tall: finder.implicitHeight + 32
        Finder { id: finder; x: 18; y: parent.height - height - 16; width: parent.width - 36; height: implicitHeight }
    }
}
