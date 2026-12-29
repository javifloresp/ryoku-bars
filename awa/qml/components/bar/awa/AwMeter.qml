import QtQuick
import Lithic

// A measure of the right pill: a small ring with its sign, the figure and, if it
// has one, what the figure is of.
Item {
    id: root
    signal activated()
    property string icon: ""
    property real part: 0
    property string note: ""
    property bool alarm: false
    // only the ring, where there is no room
    property bool bare: false
    property bool open: false
    default property alias content: middle.data
    width: row.width + (bare ? 6 : 12)
    height: 30
    Rectangle { anchors.fill: parent; radius: 15; color: root.open ? AwInk.lift : AwInk.field; opacity: root.open || hover.hovered ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Prefs.ms(130) } } }
    Row {
        id: row
        x: 3
        height: parent.height
        spacing: 5
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            // whole points: between readings that say the same nothing is drawn
            AwRing { anchors.fill: parent; thick: 3; still: true; part: Math.round(root.part * 100) / 100; alarm: root.alarm }
            Item { id: middle; anchors.centerIn: parent; width: 14; height: 14; Glyph { visible: root.icon !== ""; anchors.centerIn: parent; name: root.icon; size: 13; filled: true; ink: root.alarm ? AwInk.amber : AwInk.fg2 } }
        }
        // room for two figures, so the pill does not change size with each reading
        AwText { visible: !root.bare; anchors.verticalCenter: parent.verticalCenter; width: Math.max(two.width, implicitWidth); font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: root.alarm ? AwInk.amber : AwInk.fg; text: Math.round(root.part * 100) + "%" }
        AwText { visible: root.note !== ""; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; quiet: true; text: root.note }
    }
    TextMetrics { id: two; font.family: AwInk.sans; font.pixelSize: 12; font.weight: Font.DemiBold; text: "00%" }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.activated() }
}
