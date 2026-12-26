import QtQuick
import Ryoku.Ui.Singletons

// Workspaces: the open one is a full moon that travels.
// Always 1 to 9, plus any higher one in use. Wheel cycles, click focuses.
Item {
    id: root
    property string screenName: ""
    readonly property int open: rows.findIndex(r => r.active)
    readonly property real pitch: 25
    width: rows.length * pitch + 1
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
        width: 26
        height: 26
        radius: 13
        x: Math.max(0, root.open) * root.pitch
        color: TsInk.sel
        Behavior on x { NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: root.rows
        Item {
            id: cell
            required property var modelData
            required property int index
            x: index * root.pitch
            width: 26
            height: 26
            TsText {
                anchors.centerIn: parent
                text: String(cell.modelData.number)
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: cell.modelData.active ? TsInk.inkOnSel : cell.modelData.urgent ? TsInk.amber
                    : cell.modelData.occupied || hover.hovered ? TsInk.fg : TsInk.lift
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.modelData.key) }
        }
    }
}
