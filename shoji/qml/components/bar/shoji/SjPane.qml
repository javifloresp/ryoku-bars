import QtQuick

// A pane of the frame: a module you can press, or a tray for smaller ones.
Rectangle {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property bool open: false
    property bool passive: false
    // the ends of the bar are rounder
    property bool first: false
    property bool last: false
    property real inset: 10
    readonly property bool hot: !passive && (open || hover.hovered)
    default property alias content: row.data
    property alias gap: row.spacing

    width: row.implicitWidth + inset * 2
    height: 30
    radius: 9
    topLeftRadius: first ? 15 : 9
    bottomLeftRadius: first ? 15 : 9
    topRightRadius: last ? 15 : 9
    bottomRightRadius: last ? 15 : 9
    color: hot ? SjInk.lift : SjInk.card
    Behavior on color { ColorAnimation { duration: Prefs.ms(130) } }

    Row { id: row; anchors.centerIn: parent; spacing: 8 }
    HoverHandler { id: hover; enabled: !root.passive; cursorShape: Qt.PointingHandCursor }
    TapHandler { enabled: !root.passive; gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { enabled: !root.passive; gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        enabled: !root.passive
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
