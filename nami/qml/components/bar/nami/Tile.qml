import QtQuick
import shell.services as Ryoku

// A quick-settings toggle: icon and label; on fills it with the accent.
Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string detail: ""
    property bool on: false
    signal clicked()

    implicitHeight: 52
    radius: 16
    color: on ? Ryoku.Theme.primary : Prefs.card
    Behavior on color { ColorAnimation { duration: Motion.effectsMs } }

    StateLayer {
        anchors.fill: parent
        radius: parent.radius
        hovered: h.hovered
        pressed: t.pressed
        color: root.on ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            size: 20
            filled: root.on
            color: root.on ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.label
                color: root.on ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                visible: text.length > 0
                elide: Text.ElideRight
                text: root.detail
                color: root.on ? Ryoku.Theme.onPrimary : Ryoku.Theme.onSurfaceVariant
                opacity: 0.85
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 11
            }
        }
    }
    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: t; onTapped: root.clicked() }
}
