import QtQuick
import Lithic

// A sign of the bar, with a small figure below if it has one.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property string icon: ""
    property string value: ""
    property color ink: WkInk.fg2
    property bool open: false
    // something drawn instead of the sign
    default property alias content: place.data
    readonly property bool hot: open || hover.hovered
    width: 36
    height: value === "" ? 34 : 44
    Rectangle { anchors.fill: parent; radius: 12; color: root.open ? WkInk.lift : WkInk.field; opacity: root.hot ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    Item {
        id: place
        width: 20
        height: 20
        x: 8
        y: root.value === "" ? 7 : 5
        Glyph { visible: root.icon !== ""; anchors.centerIn: parent; name: root.icon; size: 19; filled: true; ink: root.ink }
    }
    WkText { visible: root.value !== ""; width: parent.width; y: 26; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: WkInk.fg2; text: root.value }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
