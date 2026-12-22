import QtQuick
import Lithic

// A module you can press: its content over one cut wash.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property bool hot: false
    property bool passive: false
    property real inset: 8
    default property alias content: row.data
    property alias gap: row.spacing

    implicitWidth: row.implicitWidth + inset * 2
    implicitHeight: 30

    CutRect {
        anchors.fill: parent
        cut: tap.pressed ? 9 : 5
        fill: Lithic.field
        opacity: root.hot ? 1 : hover.hovered && !root.passive ? 0.75 : 0
        Behavior on opacity { NumberAnimation { duration: Prefs.ms(hover.hovered ? 160 : 100); easing.type: Easing.OutCubic } }
        Behavior on cut { NumberAnimation { duration: Prefs.ms(90) } }
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
    }
    HoverHandler { id: hover; cursorShape: root.passive ? Qt.ArrowCursor : Qt.PointingHandCursor }
    // take the press whole, so nothing below the chip hears it
    TapHandler { id: tap; enabled: !root.passive; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { enabled: !root.passive; gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
