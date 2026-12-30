import QtQuick
import Quickshell.Widgets
import Lithic

// Who sends a notice, as a small record: its picture or, without one, a sign.
Item {
    id: root
    property string face: ""
    property string icon: "notifications"
    property color ink: EnInk.sel
    width: 44
    height: 44
    ClippingRectangle {
        anchors.fill: parent
        radius: width / 2
        color: Qt.tint(EnInk.ground, Qt.alpha(root.ink, 0.22))
        Image { id: art; anchors.centerIn: parent; width: parent.width * 0.62; height: width; visible: status === Image.Ready; source: root.face; sourceSize: Qt.size(88, 88); fillMode: Image.PreserveAspectFit; asynchronous: true }
        Glyph { anchors.centerIn: parent; visible: art.status !== Image.Ready; name: root.icon; size: Math.round(root.width * 0.5); filled: true; ink: root.ink }
    }
}
