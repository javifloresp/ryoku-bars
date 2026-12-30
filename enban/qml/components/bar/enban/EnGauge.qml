import QtQuick
import Lithic

// A level as a tile that fills; drag it, or press its sign to mute it.
Rectangle {
    id: root
    property var audio: null
    property string title: ""
    property string on: ""
    property string off: ""
    property color tone: EnInk.sel
    readonly property bool muted: audio ? audio.muted === true : false
    readonly property real part: audio && !muted ? Math.max(0, Math.min(1, Number(audio.volume) || 0)) : 0
    visible: audio !== null
    height: 42
    radius: 12
    color: EnInk.field
    Rectangle { visible: root.part > 0; width: Math.max(12, parent.width * root.part); height: parent.height; radius: 12; color: Qt.tint(EnInk.field, Qt.alpha(root.tone, 0.3)) }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function go(x) { if (root.audio) root.audio.volume = Math.max(0, Math.min(1, x / width)); }
        onPressed: mouse => go(mouse.x)
        onPositionChanged: mouse => { if (pressed) go(mouse.x); }
    }
    Glyph { x: 14; anchors.verticalCenter: parent.verticalCenter; name: root.muted ? root.off : root.on; size: 19; filled: true; ink: root.muted ? EnInk.fg3 : EnInk.fg }
    MouseArea { width: 42; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: root.audio.muted = !root.muted }
    EnText { x: 46; width: parent.width - 118; anchors.verticalCenter: parent.verticalCenter; text: root.title }
    EnText { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; color: EnInk.fg2; font.features: { "tnum": 1 }; text: root.muted ? "Silencio" : Math.round((root.audio ? root.audio.volume : 0) * 100) + " %" }
}
