import QtQuick

// A written button in a small pane.
Rectangle {
    id: root
    signal clicked()
    property alias text: words.text
    width: words.implicitWidth + 22
    height: 26
    radius: 12
    color: hover.hovered ? EnInk.lift : EnInk.field
    Behavior on color { ColorAnimation { duration: Prefs.ms(120) } }
    EnText { id: words; anchors.centerIn: parent; font.pixelSize: 12; color: hover.hovered ? EnInk.fg : EnInk.fg2 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
