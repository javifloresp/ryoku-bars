import QtQuick
import Lithic

// The sign of a card, on its own ground.
Rectangle {
    id: root
    property string icon: ""
    property color ink: AwInk.sel
    width: 40
    height: 40
    radius: 13
    color: Qt.tint(AwInk.ground, Qt.alpha(ink, 0.2))
    Glyph { anchors.centerIn: parent; name: root.icon; size: Math.round(root.width * 0.54); filled: true; ink: root.ink }
}
