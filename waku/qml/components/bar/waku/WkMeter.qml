import QtQuick
import Lithic

// A measure of the bar: a small ring with its sign, the figure below and a note
// under it if it has one.
Item {
    id: root
    signal activated()
    property string icon: ""
    property real part: 0
    property string value: Math.round(part * 100) + "%"
    property string note: ""
    property bool alarm: false
    property bool open: false
    default property alias content: middle.data
    width: 40
    height: note === "" ? 48 : 60
    Rectangle { anchors.fill: parent; radius: 12; color: root.open ? WkInk.lift : WkInk.field; opacity: root.open || hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    WkRing { x: 5; y: 3; width: 30; thick: 3; still: true; part: Math.round(root.part * 100) / 100; alarm: root.alarm }
    Item { id: middle; x: 11; y: 9; width: 18; height: 18; Glyph { visible: root.icon !== ""; anchors.centerIn: parent; name: root.icon; size: 14; ink: root.alarm ? WkInk.amber : WkInk.fg2 } }
    WkText { y: 32; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: root.alarm ? WkInk.amber : WkInk.fg; text: root.value }
    WkText { visible: root.note !== ""; y: 45; width: parent.width; horizontalAlignment: Text.AlignHCenter; quiet: true; font.pixelSize: 10; font.features: { "tnum": 1 }; text: root.note }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
}
