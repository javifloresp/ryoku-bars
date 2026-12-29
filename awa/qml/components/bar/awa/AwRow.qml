import QtQuick
import Lithic

// A line of a list: a sign, a name, what it says and a mark at the end.
Rectangle {
    id: root
    signal clicked()
    property string icon: ""
    property string title: ""
    property string note: ""
    property string side: ""
    property bool lit: false
    property bool alarm: false
    width: parent ? parent.width : 0
    height: note === "" ? 40 : 50
    radius: 12
    color: alarm ? Qt.alpha(AwInk.amber, 0.16) : lit ? Qt.alpha(AwInk.sel, 0.14) : hover.hovered ? AwInk.field : Qt.alpha(AwInk.field, 0)
    Behavior on color { ColorAnimation { duration: Prefs.ms(130) } }
    Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 20; filled: root.lit; ink: root.alarm ? AwInk.amber : root.lit ? AwInk.sel : AwInk.fg2 }
    Column {
        x: 44
        width: parent.width - 56 - (tail.visible ? tail.implicitWidth + 10 : 0)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        AwText { width: parent.width; text: root.title }
        AwTag { width: parent.width; visible: root.note !== ""; text: root.note }
    }
    AwText { id: tail; visible: text !== ""; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 12; text: root.side }
    HoverHandler { id: hover; enabled: root.enabled; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
