import QtQuick
import Quickshell
import Quickshell.Wayland
import Ryoku.Ui.Singletons
import "../../bar/enban" as K

// Enban's launcher: it comes up out of the lower edge, under any bar. The search
// is Ryoku's: its engine and its providers, loaded from the shell so they stay
// the installed version's.
Scope {
    id: root
    property string monitor: ""
    property bool open: false
    readonly property bool shown: root.open || own.active && own.item !== null && own.item.visible
    readonly property var engine: motor.item
    // done once the surface is gone, or it would be in the picture
    property var after: null

    function place(mon) {
        const names = Array.from(Quickshell.screens).map(s => String(s.name));
        return [String(mon || ""), String(Wm.focusedOutput || "")].find(n => names.includes(n)) || names[0] || "";
    }
    function show(mon) {
        if (root.engine === null || root.open)
            return;
        root.after = null;
        // while it goes away it stays on its screen
        if (!root.shown)
            root.monitor = root.place(mon);
        root.engine.active = true;
        root.engine.reset();
        own.active = true;
        root.open = true;
        K.EnFind.opened(root.monitor);
    }
    function hide() {
        if (!root.open)
            return;
        root.open = false;
        root.engine.active = false;
    }
    function toggle(mon) {
        if (root.open)
            root.hide();
        else
            root.show(mon);
    }
    function stateDump() {
        const e = root.engine;
        return { open: root.open, shown: root.shown, monitor: root.monitor, vessel: "own",
            query: e ? e.query : "", mode: e ? e.mode : "", selectedIndex: e ? e.selectedIndex : -1, resultCount: e ? e.resultCount : 0 };
    }
    onShownChanged: if (!shown && after) { const then = after; after = null; Qt.callLater(then); }

    Connections {
        target: motor.item
        function onCloseRequested() { root.hide(); }
    }

    readonly property string shell: "file://" + Quickshell.env("HOME") + "/.config/quickshell/shell/"
    Item {
        Loader { source: root.shell + "modules/launcher/shared/providers/Providers.qml" }
        Loader { id: motor; source: root.shell + "subshells/orpheus/qml/launcher/Engine.qml" }
    }

    // built once, on the first use; after that it only shows and hides
    LazyLoader {
        id: own
        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === root.monitor) || null
            visible: root.open || page.showing
            color: "transparent"
            anchors { top: true; left: true; right: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "enban-launcher"
            // on its way out it no longer takes the presses
            mask: Region { width: root.open ? win.width : 0; height: root.open ? win.height : 0 }
            K.Seeker {
                id: page
                anchors.fill: parent
                engine: root.engine
                // it starts to move once there is somewhere to be seen
                open: root.open && win.backingWindowVisible
                onDismissed: root.hide()
                onLeave: then => { root.after = then; root.hide(); }
            }
        }
    }
}
