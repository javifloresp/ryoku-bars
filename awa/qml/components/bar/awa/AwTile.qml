import QtQuick
import Lithic

// A switch as a tile: lit when it is on. With a note it is a wide one.
Rectangle {
    id: root
    signal clicked()
    property string icon: ""
    property string title: ""
    property string note: ""
    property bool on: false
    readonly property bool broad: note !== ""
    property bool alarm: false
    height: 64
    radius: 12
    color: alarm ? AwInk.amber : on ? AwInk.tint : hover.hovered ? AwInk.lift : AwInk.field
    border { width: on ? 1 : 0; color: Qt.alpha(AwInk.sel, 0.45) }
    Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
    Glyph { x: root.broad ? 14 : (root.width - width) / 2; y: root.broad ? (root.height - height) / 2 : (root.height - 42) / 2; name: root.icon; size: 20; filled: root.on; ink: root.alarm ? AwInk.inkOnSel : root.on ? AwInk.sel : AwInk.fg2 }
    AwText { visible: !root.broad; width: parent.width - 8; x: 4; y: (root.height - 42) / 2 + 27; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 11; color: root.alarm ? AwInk.inkOnSel : root.on ? AwInk.fg : AwInk.fg2; text: root.title }
    Column {
        visible: root.broad
        x: 46
        width: parent.width - 56
        anchors.verticalCenter: parent.verticalCenter
        AwText { width: parent.width; font.weight: Font.DemiBold; text: root.title }
        AwTag { width: parent.width; text: root.note }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
