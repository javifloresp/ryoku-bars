import QtQuick
import Lithic

// A round button; the main one is filled with the disc's colour.
Rectangle {
    id: root
    signal clicked()
    property string icon: ""
    property bool main: false
    width: 40
    height: 40
    radius: 20
    opacity: enabled ? 1 : 0.4
    color: main ? TsInk.sel : hover.hovered ? TsInk.lift : TsInk.field
    Glyph { anchors.centerIn: parent; name: root.icon; size: 21; ink: root.main ? TsInk.inkOnSel : TsInk.fg }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
