import QtQuick
import Lithic

// A square button with soft corners; the main one is lit paper.
Rectangle {
    id: root
    signal clicked()
    property string icon: ""
    property bool main: false
    property bool on: false
    property color tone: AwInk.sel
    width: 44
    height: 40
    radius: 12
    opacity: enabled ? 1 : 0.4
    color: main ? tone : hover.hovered ? AwInk.lift : AwInk.field
    Glyph { anchors.centerIn: parent; name: root.icon; size: 21; ink: root.main ? AwInk.inkOnSel : root.on ? root.tone : AwInk.fg }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
