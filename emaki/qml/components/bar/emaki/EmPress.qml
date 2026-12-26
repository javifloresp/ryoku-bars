import QtQuick

// A written button: words over a thin line.
Item {
    id: root
    signal clicked()
    property alias text: words.text
    width: words.implicitWidth
    height: 26
    EmText { id: words; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; quiet: !hover.hovered }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: hover.hovered ? EmInk.ink : EmInk.line }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
