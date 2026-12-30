import QtQuick
import QtQuick.Shapes
import shell.services as Ryoku
import Lithic

// The ways out, side by side. To lock and to sleep take one press; what closes
// your work has to be held until its ring is full, and letting go calls it off.
Item {
    id: root
    property bool live: false
    implicitWidth: 664
    implicitHeight: 180
    readonly property var tiles: Array.from({ length: row.count }, (_, i) => row.itemAt(i)).filter(t => t)
    readonly property var springs: tiles.map(t => t.spring)
    readonly property var loose: tiles.map(t => t.fill)
    signal stirred()
    signal done()
    readonly property var ways: [
        { what: "lock", title: "Bloquear", sign: "lock", held: false },
        { what: "suspend", title: "Suspender", sign: "bedtime", held: false },
        { what: "logout", title: "Cerrar sesión", sign: "logout", held: true },
        { what: "reboot", title: "Reiniciar", sign: "restart_alt", held: true },
        { what: "shutdown", title: "Apagar", sign: "power_settings_new", held: true }
    ]
    property int at: 0
    onLiveChanged: { release(); if (live) at = 0; }

    // --- holding --------------------------------------------------------------

    // the one that is held, or -1
    property int held: -1
    // seconds it takes, whatever the speed of the rest
    readonly property real span: 1.1
    // what is on its way, once the window is gone
    property string pending: ""
    Timer { id: away; interval: 350; onTriggered: { const what = root.pending; root.pending = ""; Ryoku.SessionActions.run(what); } }
    function go(index) {
        release();
        if (!live || pending !== "")
            return;
        pending = ways[index].what;
        away.start();
        done();
    }
    function press(index) {
        if (!live || pending !== "" || held >= 0)
            return;
        at = index;
        if (!ways[index].held) {
            go(index);
            return;
        }
        // each press from the start: many short ones do not add up
        const fill = tiles[index].fill;
        fill.to = 0;
        fill.snap();
        held = index;
    }
    function release() {
        if (held < 0)
            return;
        const tile = tiles[held];
        held = -1;
        tile.fill.send(0, 0, 0.26, 1);
        stirred();
        if (grip.activeFocus && grip.before)
            grip.before.forceActiveFocus();
        grip.before = null;
    }
    // Its own clock: with less motion the one of the window jumps to the end. And
    // a frame that comes late counts as a short one, or a pause of the computer
    // would fill the ring with nobody holding.
    FrameAnimation {
        running: root.held >= 0
        onTriggered: {
            const index = root.held, fill = root.tiles[index].fill, next = Math.min(1, fill.value + Math.min(0.034, frameTime) / root.span);
            fill.to = next;
            fill.snap();
            if (next === 1)
                root.go(index);
        }
    }
    // The window only tells of the keys that go down. While Enter is held they come
    // here, to know when it goes up; and if they stop coming, it is called off.
    Item {
        id: grip
        property Item before: null
        onActiveFocusChanged: if (!activeFocus) root.release()
        Keys.onReleased: event => {
            event.accepted = true;
            if (!event.isAutoRepeat && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter))
                root.release();
        }
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.isAutoRepeat)
                return;
            root.release();
            root.key(event);
        }
    }
    function key(event) {
        const by = event.key === Qt.Key_Left ? -1 : event.key === Qt.Key_Right ? 1 : 0;
        if (by !== 0) {
            at = Math.max(0, Math.min(ways.length - 1, at + by));
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            // one that was already down when this came up is not for it
            if (event.isAutoRepeat || held >= 0)
                return true;
            press(at);
            if (held >= 0) {
                grip.before = root.Window.activeFocusItem;
                grip.forceActiveFocus();
            }
        } else {
            return false;
        }
        return true;
    }

    // --- what is seen ---------------------------------------------------------

    Repeater {
        id: row
        model: root.ways
        Piece {
            id: tile
            required property var modelData
            required property int index
            readonly property EnSpring fill: EnSpring { grain: 0.004 }
            readonly property bool holding: root.held === index
            readonly property color ink: modelData.held ? EnInk.amber : EnInk.sel
            objectName: "salida-" + modelData.what
            x: 16 + index * 128
            y: 16
            width: 120
            height: 148
            Rectangle { anchors.fill: parent; radius: 18; color: over.containsMouse || root.at === tile.index ? EnInk.field : EnInk.card }
            Item {
                x: 24
                y: 14
                width: 72
                height: 72
                scale: 1 + 0.08 * tile.fill.value
                Rectangle { anchors.centerIn: parent; width: 56; height: 56; radius: 28; color: Qt.tint(EnInk.ground, Qt.alpha(tile.ink, 0.2 + 0.3 * tile.fill.value)) }
                Glyph { anchors.centerIn: parent; name: tile.modelData.sign; size: 27; filled: true; ink: tile.ink }
                Shape {
                    anchors.fill: parent
                    visible: tile.modelData.held
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeColor: EnInk.lift; strokeWidth: 4; fillColor: "transparent"; PathAngleArc { centerX: 36; centerY: 36; radiusX: 33; radiusY: 33; startAngle: 0; sweepAngle: 360 } }
                    ShapePath {
                        strokeColor: tile.ink
                        strokeWidth: tile.fill.value > 0.002 ? 4 : -1
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 36; centerY: 36; radiusX: 33; radiusY: 33; startAngle: -90; sweepAngle: 360 * tile.fill.value }
                    }
                }
            }
            EnText { y: 94; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; font.weight: Font.DemiBold; text: tile.modelData.title }
            EnTag { objectName: "nota"; y: 117; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: tile.holding ? tile.ink : EnInk.fg3; text: tile.holding ? "Suelta para cancelar" : tile.modelData.held ? "Mantén presionado" : "Una pulsación" }
            MouseArea {
                id: over
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: if (tile.modelData.held) root.press(tile.index)
                onClicked: if (!tile.modelData.held) root.press(tile.index)
                onReleased: if (tile.holding) root.release()
                onCanceled: if (tile.holding) root.release()
                // off it, it is no longer held
                onContainsMouseChanged: if (!containsMouse && tile.holding && pressed) root.release()
            }
        }
    }
}
