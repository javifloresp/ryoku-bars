import QtQuick
import Ryoku.Ui.Singletons
import shell.services as Ryoku

// Workspaces as dots that morph: the active one stretches into a pill, ones
// with windows are solid, empty ones are small and dim. Always 1..count, plus
// any higher workspace that is in use. Wheel cycles, click focuses.
Item {
    id: root
    property string screenName: ""
    property int count: 9
    readonly property real slot: 20

    implicitWidth: row.implicitWidth + 12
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

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.rows

            Item {
                id: cell
                required property var modelData
                readonly property bool active: modelData.active
                readonly property bool occupied: modelData.occupied

                width: active ? root.slot + 16 : root.slot
                height: root.slot
                Behavior on width {
                    NumberAnimation {
                        duration: Motion.spatialFastMs
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.spatialFast
                    }
                }

                StateLayer {
                    anchors.fill: parent
                    hovered: hover.hovered
                    pressed: tap.pressed
                }

                Rectangle {
                    id: dot
                    anchors.centerIn: parent
                    width: cell.active ? cell.width - 8 : cell.occupied ? 8 : 6
                    height: cell.active ? 8 : width
                    radius: height / 2
                    color: cell.modelData.urgent ? Ryoku.Theme.error
                        : cell.active || cell.occupied ? Ryoku.Theme.primary
                        : Ryoku.Theme.onSurfaceVariant
                    opacity: cell.active ? 1 : cell.occupied ? 0.7 : 0.35

                    Behavior on width {
                        NumberAnimation {
                            duration: Motion.spatialFastMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.spatialFast
                        }
                    }
                    Behavior on height {
                        NumberAnimation {
                            duration: Motion.spatialFastMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.spatialFast
                        }
                    }
                    Behavior on color { ColorAnimation { duration: Motion.effectsMs } }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: Motion.effectsMs
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.effects
                        }
                    }
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    id: tap
                    onTapped: Wm.focusWorkspace(cell.modelData.key)
                }
            }
        }
    }
}
