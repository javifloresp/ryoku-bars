import QtQuick
import Lithic

// A small figure with its sign.
Rectangle {
    id: root
    property string icon: ""
    property string says: ""
    property bool alarm: false
    visible: says !== ""
    width: words.implicitWidth + 33
    height: 26
    radius: 13
    color: EnInk.ground
    Glyph { x: 8; anchors.verticalCenter: parent.verticalCenter; name: root.icon; size: 15; filled: true; ink: root.alarm ? EnInk.amber : EnInk.sel }
    EnText { id: words; x: 25; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: root.alarm ? EnInk.amber : EnInk.fg; text: root.says }
}
