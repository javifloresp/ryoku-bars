import QtQuick
import Ryoku.Ui.Singletons

// Workspaces as dots; the open one stretches into a bar. At least five, plus
// any higher one in use. The wheel moves through them, a press goes to one.
Item {
    id: root
    property string screenName: ""
    readonly property int open: rows.findIndex(r => r.active)
    readonly property real pitch: 20
    width: 36
    height: rows.length * pitch + 12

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
        // by number, so a dot stays and stretches instead of being made again
        model: root.rows.length
        Item {
            id: cell
            required property int index
            readonly property var row: root.rows[index] || ({})
            width: root.width
            height: root.pitch + (row.active ? 12 : 0)
            y: index * root.pitch + (root.open >= 0 && index > root.open ? 12 : 0)
            Behavior on y { WkMove {} }
            Rectangle {
                anchors.centerIn: parent
                width: 8
                height: cell.row.active ? 22 : 8
                radius: 4
                color: cell.row.active ? WkInk.sel : cell.row.urgent ? WkInk.amber : hover.hovered ? WkInk.fg : cell.row.occupied ? WkInk.fg2 : WkInk.lift
                Behavior on height { WkMove {} }
                Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.row.key) }
        }
    }
}
