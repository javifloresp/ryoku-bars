import QtQuick

// A written button in a small pill.
Rectangle {
    id: root
    signal clicked()
    property alias text: words.text
    width: words.implicitWidth + 22
    height: 26
    radius: 13
    color: hover.hovered ? TsInk.lift : TsInk.field
    Behavior on color { ColorAnimation { duration: Prefs.ms(120) } }
    TsText { id: words; anchors.centerIn: parent; font.pixelSize: 12; color: hover.hovered ? TsInk.fg : TsInk.fg2 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
