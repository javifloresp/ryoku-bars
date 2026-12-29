import QtQuick
import Ryoku.Ui.Singletons

// Workspaces by number; the open one is lit. At least five, plus any higher one
// in use. The wheel moves through them, a press goes to one.
Row {
    id: root
    property string screenName: ""
    spacing: 2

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
            width: 28
            height: 28
            radius: 14
            color: row.active ? AwInk.sel : hover.hovered ? AwInk.field : Qt.alpha(AwInk.field, 0)
            Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
            AwText {
                anchors.centerIn: parent
                font.weight: Font.DemiBold
                text: String(cell.index + 1)
                color: cell.row.active ? AwInk.inkOnSel : cell.row.urgent ? AwInk.amber : cell.row.occupied ? AwInk.fg : AwInk.fg3
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.row.key) }
        }
    }
}
