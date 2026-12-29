import QtQuick
import Lithic

// A sign of a pill, that opens its section.
Item {
    id: root
    signal activated()
    property string icon: ""
    property color ink: AwInk.fg2
    property bool open: false
    width: 30
    height: 28
    Rectangle { anchors.fill: parent; radius: height / 2; color: root.open ? AwInk.lift : AwInk.field; opacity: root.open || hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    Glyph { anchors.centerIn: parent; name: root.icon; size: 18; filled: true; ink: root.open ? AwInk.fg : root.ink }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
}
