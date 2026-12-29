import QtQuick
import Lithic

// The cover as a record. Without a cover, a note.
Item {
    id: root
    property url cover: ""
    // how far it has turned, in radians
    property real turn: 0
    // with its hole and its shine
    property bool record: true
    readonly property bool loading: art.status === Image.Loading
    height: width
    Image { id: art; visible: false; source: root.cover; sourceSize: Qt.size(root.width * 2, root.width * 2); fillMode: Image.PreserveAspectCrop; asynchronous: true; mipmap: true }
    Rectangle {
        visible: art.status !== Image.Ready
        anchors.fill: parent
        radius: width / 2
        color: AwInk.field
        Glyph { anchors.centerIn: parent; name: "music_note"; size: root.width * 0.5; filled: true; ink: AwInk.fg3 }
    }
    ShaderEffect {
        visible: art.status === Image.Ready
        anchors.fill: parent
        property var source: art
        property real turn: root.turn
        property real record: root.record ? 1 : 0
        property color middle: AwInk.card
        readonly property vector2d size: Qt.vector2d(width, height)
        // the part of the picture that is a square
        readonly property vector2d fit: art.implicitWidth > art.implicitHeight ? Qt.vector2d(art.implicitHeight / art.implicitWidth, 1) : Qt.vector2d(1, art.implicitWidth / Math.max(1, art.implicitHeight))
        fragmentShader: Qt.resolvedUrl("plate.frag.qsb")
    }
}
