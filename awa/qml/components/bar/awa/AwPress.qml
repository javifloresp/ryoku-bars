import QtQuick

// A written button in a small pane.
Rectangle {
    id: root
    signal clicked()
    property alias text: words.text
    width: words.implicitWidth + 22
    height: 26
    radius: 12
    color: hover.hovered ? AwInk.lift : AwInk.field
    Behavior on color { ColorAnimation { duration: Prefs.ms(120) } }
    AwText { id: words; anchors.centerIn: parent; font.pixelSize: 12; color: hover.hovered ? AwInk.fg : AwInk.fg2 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
