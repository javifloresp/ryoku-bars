import QtQuick
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The cover as a disc.
ClippingRectangle {
    id: root
    property string source: Ryoku.Media.player ? String(Ryoku.Music.coverFor(Ryoku.Media.player) || "") : ""
    radius: width / 2
    color: WkInk.lift
    Glyph { visible: art.status !== Image.Ready; anchors.centerIn: parent; name: "music_note"; size: Math.round(root.width * 0.3); ink: WkInk.fg3 }
    Image { id: art; anchors.fill: parent; source: root.source; sourceSize: Qt.size(320, 320); fillMode: Image.PreserveAspectCrop; asynchronous: true }
}
