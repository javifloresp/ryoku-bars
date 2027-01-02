import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// The open apps, one icon each, in the order of their workspaces. A press goes
// to the app, and again to its next window.
Column {
    id: root
    property real room: 400
    readonly property real pitch: 40
    spacing: 4

    readonly property string focusedId: Wm.focusedWindow ? String(Wm.focusedWindow.id || "") : ""
    readonly property var windows: Array.from(Wm.windows || []).filter(w => w && w.appId)
        .sort((a, b) => Number(a.workspace) - Number(b.workspace) || (String(a.id) < String(b.id) ? -1 : 1))
    readonly property var names: [...new Set(windows.map(w => String(w.appId)))].slice(0, Math.max(0, Math.floor(room / pitch)))

    function go(name) {
        const own = root.windows.filter(w => String(w.appId) === name);
        if (own.length === 0)
            return;
        const at = own.findIndex(w => String(w.id) === root.focusedId);
        Wm.focusWindow(own[(at + 1) % own.length].id);
    }
    Repeater {
        model: ScriptModel { values: root.names }
        Item {
            id: app
            required property string modelData
            readonly property bool focused: root.windows.some(w => String(w.appId) === modelData && String(w.id) === root.focusedId)
            width: 36
            height: 36
            Rectangle { anchors.fill: parent; radius: 12; color: WkInk.field; opacity: hover.hovered || app.focused ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
            Image {
                id: art
                anchors.centerIn: parent
                width: 22
                height: 22
                source: Ryoku.Icons.appIcon(app.modelData)
                sourceSize: Qt.size(64, 64)
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
            Glyph { visible: art.status !== Image.Ready; anchors.centerIn: parent; name: "web_asset"; size: 20; ink: WkInk.fg2 }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.go(app.modelData) }
        }
    }
}
