import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// Workspaces by number, each with the icons of its apps; the open one is lit. At
// least five, plus any higher one in use. The wheel moves through them, a press
// goes to one, and a press on an icon to that app.
Row {
    id: root
    property string screenName: ""
    spacing: 2
    // what is left beside the open island; with little, fewer icons for each
    property real room: 10000
    function appsOn(n) { return Prefs.s.showApps ? [...new Set(Array.from(Wm.windows || []).filter(w => w && w.appId && Number(w.workspace) === n).map(w => String(w.appId)))] : []; }
    readonly property int most: {
        const counts = rows.map((r, i) => appsOn(i + 1).length);
        const wide = most => 12 + counts.reduce((sum, n) => sum + 32 + (n === 0 ? 0 : n > most ? Math.max(0, most - 1) * 23 + 26 : n * 23 + 3), 0);
        return [4, 2, 1].find(most => wide(most) <= root.room) ?? 0;
    }

    readonly property var rows: {
        const live = Wm.workspaces || [], byNum = ({});
        let last = 5;
        for (const w of live) {
            const n = Number(w.name || w.id);
            if (w.special === true || !Number.isInteger(n) || n < 1
                    || root.screenName !== "" && String(w.output || "") !== "" && String(w.output) !== root.screenName)
                continue;
            byNum[n] = { key: w.id !== undefined ? w.id : w.name, active: w.active === true,
                occupied: w.occupied === true || Number(w.windows) > 0, urgent: w.urgent === true };
            if (byNum[n].occupied || byNum[n].active)
                last = Math.max(last, n);
        }
        return Array.from({ length: last }, (_, i) => Object.assign({ key: String(i + 1), active: false, occupied: false, urgent: false }, byNum[i + 1] || {}));
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => Wm.cycleWorkspace(event.angleDelta.y > 0 ? -1 : 1)
    }
    Repeater {
        // by number, so each one stays instead of being made again
        model: root.rows.length
        Rectangle {
            id: cell
            required property int index
            readonly property var row: root.rows[index] || ({})
            // one icon for each app, however many windows it has
            readonly property var apps: root.most > 0 ? root.appsOn(index + 1) : []
            readonly property int over: apps.length > root.most ? apps.length - Math.max(0, root.most - 1) : 0
            width: 30 + (icons.width > 0 ? icons.width + 6 : 0)
            height: 30
            radius: 15
            color: row.active ? AwInk.lift : hover.hovered ? AwInk.field : Qt.alpha(AwInk.field, 0)
            Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.row.key) }
            AwText {
                width: 30
                height: 30
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.weight: Font.Bold
                text: String(cell.index + 1)
                color: cell.row.active ? AwInk.sel : cell.row.urgent ? AwInk.amber : cell.row.occupied ? AwInk.fg2 : AwInk.fg3
            }
            Row {
                id: icons
                x: 28
                height: 30
                spacing: 3
                opacity: cell.row.active ? 1 : 0.72
                Repeater {
                    model: ScriptModel { values: cell.over > 0 ? cell.apps.slice(0, cell.apps.length - cell.over) : cell.apps }
                    Item {
                        id: app
                        required property string modelData
                        width: 20
                        height: 30
                        Image { id: art; anchors.centerIn: parent; width: 18; height: 18; source: Ryoku.Icons.appIcon(app.modelData); sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit; asynchronous: true }
                        Glyph { visible: art.status !== Image.Ready; anchors.centerIn: parent; name: "web_asset"; size: 17; ink: AwInk.fg2 }
                        // again, to its next window
                        TapHandler {
                            gesturePolicy: TapHandler.ReleaseWithinBounds
                            onTapped: {
                                const own = Array.from(Wm.windows || []).filter(w => w && String(w.appId) === app.modelData && Number(w.workspace) === cell.index + 1);
                                const at = own.findIndex(w => Wm.focusedWindow && String(w.id) === String(Wm.focusedWindow.id));
                                if (own.length > 0)
                                    Wm.focusWindow(own[(at + 1) % own.length].id);
                            }
                        }
                    }
                }
                AwText { visible: cell.over > 0; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; quiet: true; text: "+" + cell.over }
            }
        }
    }
}
