import QtQuick
import Ryoku.Ui.Singletons
import Lithic

// Workspaces as a numbered index: a cut mark travels to the open one, those
// with windows carry a small square. Always 1..count, plus any higher one in
// use. Wheel cycles, click focuses.
Item {
    id: root
    property string screenName: ""
    property int count: 9
    readonly property int open: rows.findIndex(r => r.active)

    implicitWidth: rows.length * 23
    implicitHeight: 26

    readonly property var rows: {
        const live = Wm.workspaces || [];
        const byNum = ({});
        let last = root.count;
        for (let i = 0; i < live.length; ++i) {
            const w = live[i];
            if (w.special === true)
                continue;
            if (root.screenName.length > 0 && String(w.output || "").length > 0
                    && String(w.output) !== root.screenName)
                continue;
            const n = Number(w.name || w.id);
            if (!Number.isInteger(n) || n < 1)
                continue;
            const windows = Number(w.windows) || 0;
            byNum[n] = {
                key: w.id !== undefined ? w.id : w.name,
                active: w.active === true,
                occupied: w.occupied === true || windows > 0,
                urgent: w.urgent === true
            };
            if (n > last && (byNum[n].occupied || byNum[n].active))
                last = n;
        }
        const out = [];
        for (let n = 1; n <= last; ++n)
            out.push(Object.assign({ number: n, key: String(n), active: false, occupied: false, urgent: false }, byNum[n] || {}));
        return out;
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => Wm.cycleWorkspace(event.angleDelta.y > 0 ? -1 : 1)
    }

    CutRect {
        visible: root.open >= 0
        x: Math.max(0, root.open) * 23
        width: 23
        height: 26
        cut: 5
        fill: Lithic.field
        Behavior on x { NumberAnimation { duration: Prefs.ms(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curveMove } }
    }
    Repeater {
        model: root.rows
        Item {
            id: cell
            required property var modelData
            required property int index
            readonly property color ink: modelData.urgent ? Lithic.amber : modelData.active ? Lithic.gold
                : modelData.occupied || hover.hovered ? Lithic.fg : Lithic.fg3
            x: index * 23
            width: 23
            height: 26
            opacity: modelData.active || modelData.occupied || modelData.urgent || hover.hovered ? 1 : 0.6
            Text {
                anchors.centerIn: parent
                text: String(cell.modelData.number).padStart(2, "0")
                color: cell.ink
                font.family: Lithic.font.mono
                font.pixelSize: 9
                renderType: Text.NativeRendering
                Behavior on color { ColorAnimation { duration: Prefs.ms(120) } }
            }
            Rectangle {
                visible: cell.modelData.occupied
                x: 10
                y: 20
                width: 3
                height: 3
                color: cell.ink
            }
            HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: Wm.focusWorkspace(cell.modelData.key) }
        }
    }
}
