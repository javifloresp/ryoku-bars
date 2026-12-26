import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "../../bar/shoji" as K

// Shoji's launcher. Where Shoji is the bar, its own window comes down with the
// search; under another bar, a loose window comes out of the top edge. The search is Ryoku's: its engine and its providers, loaded from
// the shell so they stay the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property var board: K.SjFind.boards[monitor] || null
    readonly property bool shown: root.open || root.board !== null && root.board.popup === "find" || own.active && own.item !== null && own.item.come > 0
    readonly property var engine: motor.item

    function place(mon) {
        const names = Array.from(Quickshell.screens).map(s => String(s.name));
        return [String(mon || ""), String(Wm.focusedOutput || "")].find(n => names.includes(n)) || names[0] || "";
    }
    function show(mon) {
        if (root.engine === null)
            return;
        root.monitor = root.place(mon);
        K.SjFind.engine = root.engine;
        root.engine.active = true;
        root.engine.reset();
        root.open = true;
        if (root.board)
            root.board.find();
        else
            own.active = true;
    }
    function hide() {
        if (!root.open)
            return;
        root.open = false;
        root.engine.active = false;
        if (root.board && root.board.finding)
            root.board.close();
    }
    function toggle(mon) {
        if (root.open)
            root.hide();
        else
            root.show(mon);
    }
    function stateDump() {
        const e = root.engine;
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: root.board ? "shoji" : "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }

    Connections {
        target: K.SjFind
        function onLeft(name) { if (name === root.monitor) root.hide(); }
        function onDismissed() { root.hide(); }
    }
    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }
    Component.onDestruction: if (K.SjFind.engine === motor.item) K.SjFind.engine = null

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    LazyLoader {
        id: own
        PanelWindow {
            id: win
            readonly property real come: pane.come
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || come > 0
            onVisibleChanged: if (visible) page.start()
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "shoji-launcher"
            MouseArea { anchors.fill: parent; onPressed: root.hide() }
            K.SjWindow {
                id: pane
                shown: root.open && page.height > 0
                x: Math.round((parent.width - width) / 2)
                y: 8
                width: 580
                height: page.implicitHeight + 36
                MouseArea { anchors.fill: parent }
                K.Finder { id: page; x: 20; y: 18; width: parent.width - 40; height: implicitHeight }
            }
        }
    }
}
