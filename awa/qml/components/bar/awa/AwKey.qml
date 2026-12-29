import QtQuick
import Lithic

// A sign of a pill, that opens its section. It can say something beside it.
Item {
    id: root
    signal activated()
    signal secondary()
    signal wheeled(int steps)
    property string icon: ""
    property string value: ""
    property color ink: AwInk.fg2
    property bool open: false
    width: value === "" ? 30 : 30 + words.implicitWidth + 9
    height: 30
    Rectangle { anchors.fill: parent; radius: 15; color: root.open ? AwInk.lift : AwInk.field; opacity: root.open || hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    Glyph { x: 6; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 18; filled: true; ink: root.ink }
    AwText { id: words; visible: root.value !== ""; x: 29; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.value }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; acceptedButtons: Qt.RightButton; onTapped: root.secondary() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.wheeled(event.angleDelta.y > 0 ? 1 : -1)
    }
}
