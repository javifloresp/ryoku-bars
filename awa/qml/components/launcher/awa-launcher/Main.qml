import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "../../bar/awa" as K

// Awa's launcher. The island grows into it, or it hangs from the top of the
// screen under another bar. The search is Ryoku's: its engine and its providers,
// loaded from the shell so they stay the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property var board: K.AwFind.boards[monitor] || null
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
        K.AwFind.engine = root.engine;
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
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: root.board ? "awa" : "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }

    Connections {
        target: K.AwFind
        function onLeft(name) { if (name === root.monitor) root.hide(); }
        function onDismissed() { root.hide(); }
    }
    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }
    Component.onDestruction: if (K.AwFind.engine === motor.item) K.AwFind.engine = null

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    LazyLoader {
        id: own
        PanelWindow {
            id: win
            property real come: root.open ? 1 : 0
            Behavior on come { NumberAnimation { duration: K.Prefs.ms(260); easing.type: Easing.OutCubic } }
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || come > 0
            onVisibleChanged: if (visible) page.start()
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "awa-launcher"
            MouseArea { anchors.fill: parent; onPressed: root.hide() }
            Rectangle {
                y: 60 - 20 * (1 - win.come)
                anchors.horizontalCenter: parent.horizontalCenter
                width: 640
                height: page.implicitHeight + 36
                radius: 26
                color: K.AwInk.ground
                opacity: win.come
                MouseArea { anchors.fill: parent }
                K.Finder { id: page; x: 18; y: 18; width: parent.width - 36; height: implicitHeight; onLeave: then => { root.hide(); then(); } }
            }
        }
    }
}
