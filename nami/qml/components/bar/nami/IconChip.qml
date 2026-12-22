import QtQuick
import shell.services as Ryoku

// A small clickable chip: a glyph or picture, and an optional label.
Item {
    id: root
    signal activated()
    property string icon: ""
    property url image: ""
    property string label: ""
    property color tint: Ryoku.Theme.onSurfaceVariant
    property bool hot: false
    property bool filled: false

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Math.max(20, Prefs.s.islandHeight - 8)

    StateLayer { anchors.fill: parent; hovered: h.hovered || root.hot; pressed: t.pressed }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5
        Image {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.image.toString().length > 0
            width: 17
            height: 17
            source: root.image
            sourceSize: Qt.size(34, 34)
        }
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.image.toString().length === 0
            text: root.icon
            size: 15
            filled: root.filled
            color: root.tint
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.label.length > 0
            text: root.label
            color: Ryoku.Theme.onSurface
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 12
            font.features: { "tnum": 1 }
        }
    }
    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: t; onTapped: root.activated() }
}
