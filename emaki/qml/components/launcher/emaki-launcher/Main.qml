import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "../../bar/emaki" as E

// Emaki's launcher. Where Emaki is the bar, its own sheet comes further down
// with the search on it; under another bar, a sheet of its own comes out of the
// top edge. The search is Ryoku's: its engine and its providers, loaded from
// the shell so they stay the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property var board: E.EmFind.boards[monitor] || null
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
        E.EmFind.engine = root.engine;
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
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: root.board ? "emaki" : "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }

    Connections {
        target: E.EmFind
        function onLeft(name) { if (name === root.monitor) root.hide(); }
        function onDismissed() { root.hide(); }
    }
    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }
    Component.onDestruction: if (E.EmFind.engine === motor.item) E.EmFind.engine = null

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    LazyLoader {
        id: own
        PanelWindow {
            id: win
            readonly property real tall: page.implicitHeight + 46
            property real come: root.open && page.height > 0 ? 1 : 0
            Behavior on come { NumberAnimation { duration: E.Prefs.ms(root.open ? 420 : 300); easing.type: root.open ? Easing.OutCubic : Easing.InCubic } }
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || come > 0
            onVisibleChanged: if (visible) page.start()
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "emaki-launcher"
            MouseArea { anchors.fill: parent; onPressed: root.hide() }
            E.Paper {
                width: parent.width
                height: win.tall + 160
                stripTall: -100
                clock: false
                windowX: width / 2
                windowWidth: 944
                windowTall: win.come * (win.tall + 30) - 60 * (1 - win.come)
            }
            Item {
                x: Math.round((parent.width - width) / 2)
                width: 920
                height: Math.max(0, win.come * (win.tall + 20))
                clip: true
                opacity: Math.max(0, win.come * 2 - 1)
                MouseArea { anchors.fill: parent }
                E.EmKanji { x: 24; y: 24; font.pixelSize: 29; text: "探" }
                E.Finder { id: page; x: 76; y: 24; width: parent.width - 104; height: implicitHeight }
            }
        }
    }
}
