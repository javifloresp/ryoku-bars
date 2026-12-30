import QtQuick
import Lithic

// A sign of a pane, that opens its section: an icon or a measure in a small ring,
// and what it says beside it.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property string icon: ""
    property color ink: EnInk.fg2
    // from 0 to 1, or -1 if it measures nothing
    property real part: -1
    property bool alarm: false
    property bool on: false
    default property alias content: middle.data
    property alias words: row.data
    readonly property real mark: 28
    width: mark + (row.width > 0 ? row.width + 10 : 2)
    height: 30
    Rectangle { anchors.fill: parent; radius: 11; color: root.on ? EnInk.lift : hover.hovered ? EnInk.field : Qt.alpha(EnInk.field, 0); Behavior on color { ColorAnimation { duration: Prefs.ms(160) } } }
    Item {
        id: middle
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 24
        height: 24
        // whole points: between readings that say the same nothing is drawn
        EnRing { visible: root.part >= 0; anchors.fill: parent; part: Math.round(root.part * 100) / 100; ink: root.alarm ? EnInk.amber : EnInk.sel }
        Glyph { visible: root.icon !== ""; anchors.centerIn: parent; name: root.icon; size: root.part >= 0 ? 12 : 17; filled: true; ink: root.alarm ? EnInk.amber : root.ink }
    }
    Row { id: row; x: root.mark + 3; anchors.verticalCenter: parent.verticalCenter; spacing: 6 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        // a touchpad sends the notch of a wheel in many small parts
        property real owed: 0
        onWheel: event => {
            owed += event.angleDelta.y / 120;
            const steps = Math.trunc(owed);
            owed -= steps;
            if (steps !== 0)
                root.wheeled(steps);
        }
    }
}
