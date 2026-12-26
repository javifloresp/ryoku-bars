import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "../../bar/tsuki" as K

// Tsuki's launcher. Where Tsuki is the bar, its own hole grows with the search
// inside; under another bar, a hole of its own opens at the top edge. The search is Ryoku's: its engine and its providers, loaded from
// the shell so they stay the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property var board: K.TsFind.boards[monitor] || null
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
        K.TsFind.engine = root.engine;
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
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: root.board ? "tsuki" : "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }

    Connections {
        target: K.TsFind
        function onLeft(name) { if (name === root.monitor) root.hide(); }
        function onDismissed() { root.hide(); }
    }
    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }
    Component.onDestruction: if (K.TsFind.engine === motor.item) K.TsFind.engine = null

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    LazyLoader {
        id: own
        PanelWindow {
            id: win
            // a circle around the page
            readonly property real full: Math.hypot(228, page.implicitHeight / 2 - 12) + 26
            property real come: root.open && page.height > 0 ? 1 : 0
            Behavior on come { NumberAnimation { duration: K.Prefs.ms(root.open ? 420 : 300); easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || come > 0
            onVisibleChanged: if (visible) page.start()
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "tsuki-launcher"
            MouseArea { anchors.fill: parent; onPressed: root.hide() }
            K.Hole {
                x: (parent.width - width) / 2
                width: Math.min(parent.width, 2 * (win.full + 440))
                height: win.full + middle + 70
                radius: Math.max(1, win.full * win.come)
                middle: page.implicitHeight / 2 + 30
                reach: 400 * Math.max(0.1, win.come)
                open: 1
                opacity: Math.min(1, win.come * 4)
            }
            MouseArea {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 20
                width: 480
                height: page.implicitHeight + 20
                opacity: Math.max(0, win.come * 2 - 1)
                scale: 0.86 + 0.14 * win.come
                K.Finder { id: page; y: 10; width: 480; height: implicitHeight }
            }
        }
    }
}
