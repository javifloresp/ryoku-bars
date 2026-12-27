import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import Lithic
import "../../bar/kizami" as K

// Kizami's launcher. Where Kizami is the bar, its own sheet unfolds under the
// clock with the search; under another bar, a loose sheet unfolds near the top.
// The search is Ryoku's: its engine and its providers, loaded from the shell so
// they stay the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property var board: K.KiFind.boards[monitor] || null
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
        K.KiFind.engine = root.engine;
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
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: root.board ? "kizami" : "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }

    Connections {
        target: K.KiFind
        function onLeft(name) { if (name === root.monitor) root.hide(); }
        function onDismissed() { root.hide(); }
    }
    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }
    Component.onDestruction: if (K.KiFind.engine === motor.item) K.KiFind.engine = null

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    LazyLoader {
        id: own
        PanelWindow {
            id: win
            readonly property real come: pane.height / Math.max(1, pane.fullHeight)
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || come > 0
            onVisibleChanged: if (visible) page.start()
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "kizami-launcher"
            MouseArea { anchors.fill: parent; onPressed: root.hide() }
            K.Sheet {
                id: pane
                side: 0
                page: 9
                place: "Buscar"
                gloss: "探す"
                code: "BUSCAR"
                fullHeight: page.implicitHeight + 101
                x: Math.round((parent.width - width) / 2)
                y: 12
                width: 600
                height: root.open ? fullHeight : 0
                visible: height > 1
                opacity: root.open ? 1 : 0
                Behavior on height { NumberAnimation { duration: K.Prefs.ms(root.open ? 440 : 380); easing.type: Easing.BezierSpline; easing.bezierCurve: root.open ? Lithic.curveOpen : Lithic.curveClose } }
                Behavior on opacity { NumberAnimation { duration: root.open ? 0 : K.Prefs.ms(380); easing.type: Easing.InQuad } }
                MouseArea { anchors.fill: parent; z: -1 }
                Item {
                    x: 30
                    y: 59
                    width: parent.width - 60
                    height: Math.max(0, Math.min(parent.height - 59, pane.fullHeight - 93))
                    clip: true
                    K.Finder { id: page; width: parent.width; height: implicitHeight }
                }
            }
        }
    }
}
