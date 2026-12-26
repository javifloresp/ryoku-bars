import QtQuick
import QtQuick.Effects
import Lithic

// A record's cover with soft corners, or a note when there is none.
Item {
    id: root
    property string source: ""
    property real corner: 8
    Rectangle { anchors.fill: parent; radius: root.corner; visible: art.status !== Image.Ready; color: SjInk.field; Glyph { anchors.centerIn: parent; name: "music_note"; size: 15; ink: SjInk.sel } }
    Image { id: art; anchors.fill: parent; visible: false; source: root.source; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectCrop; asynchronous: true }
    Rectangle { id: shape; anchors.fill: parent; radius: root.corner; visible: false; layer.enabled: true }
    MultiEffect { anchors.fill: parent; visible: art.status === Image.Ready; source: art; maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
}
