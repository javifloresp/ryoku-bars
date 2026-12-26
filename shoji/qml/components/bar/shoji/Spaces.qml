import QtQuick
import Ryoku.Ui.Singletons

// Workspaces: the open one is a lit pane that travels.
// Always 1 to 9, plus any higher one in use. Wheel cycles, click focuses.
Item {
    id: root
    property string screenName: ""
    readonly property int open: rows.findIndex(r => r.active)
    readonly property real pitch: 24
    width: rows.length * pitch
    height: 26

    readonly property var rows: {
        const live = Wm.workspaces || [], byNum = ({});
        let last = 9;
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
        return Array.from({ length: last }, (_, i) => Object.assign({ number: i + 1, key: String(i + 1), active: false, occupied: false, urgent: false }, byNum[i + 1] || {}));
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => Wm.cycleWorkspace(event.angleDelta.y > 0 ? -1 : 1)
    }
    Rectangle {
        visible: root.open >= 0
        width: 24
        height: 24
        y: 1
        radius: 12
        x: Math.max(0, root.open) * root.pitch
        color: SjInk.sel
        Behavior on x { NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: root.rows
        Item {
            id: cell
            required property var modelData
            required property int index
            x: index * root.pitch
            width: 24
            height: 26
            SjText {
                anchors.centerIn: parent
                text: String(cell.modelData.number)
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: cell.modelData.active ? SjInk.inkOnSel : cell.modelData.urgent ? SjInk.amber
                    : cell.modelData.occupied || hover.hovered ? SjInk.fg : SjInk.lift
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.modelData.key) }
        }
    }
}
