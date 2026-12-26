import QtQuick
import Ryoku.Ui.Singletons

// Workspaces as Japanese numerals; the open one is circled in one stroke.
// Always 1 to 9, plus any higher one in use. Wheel cycles, click focuses.
Item {
    id: root
    property string screenName: ""
    readonly property int open: rows.findIndex(r => r.active)
    readonly property real pitch: 24
    width: rows.length * pitch
    height: 32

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
    Enso {
        visible: root.open >= 0
        width: 28
        height: 28
        x: Math.max(0, root.open) * root.pitch + (root.pitch - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        Behavior on x { NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.OutCubic } }
    }
    Repeater {
        model: root.rows
        Item {
            id: cell
            required property var modelData
            required property int index
            x: index * root.pitch
            width: root.pitch
            height: root.height
            Text {
                anchors.centerIn: parent
                text: EmInk.numeral(cell.modelData.number)
                color: cell.modelData.urgent ? EmInk.alarm : EmInk.ink
                opacity: cell.modelData.active || cell.modelData.occupied || cell.modelData.urgent ? 1 : hover.hovered ? 0.75 : 0.32
                font.family: EmInk.brush
                font.pixelSize: cell.modelData.active ? 12 : 14
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.modelData.key) }
        }
    }
}
