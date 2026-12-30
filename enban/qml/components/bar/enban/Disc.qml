import QtQuick
import Quickshell.Widgets
import Lithic

// The record: the cover turns, the rays around it follow the sound and stay in
// place. It is always drawn at one size; who carries it scales it.
Item {
    id: root
    readonly property real face: 168
    property bool shown: true
    width: face
    height: face
    onShownChanged: Tune.watch(root, shown)
    Component.onCompleted: Tune.watch(root, shown)
    Component.onDestruction: Tune.watch(root, false)

    Repeater {
        model: Tune.rays
        Item {
            id: ray
            required property int index
            x: root.face / 2
            y: root.face / 2
            rotation: index * 360 / Tune.rays
            Rectangle {
                width: 4
                height: 4 + 17 * Tune.heat[ray.index]
                x: -2
                y: -root.face / 2 - 5 - height
                radius: 2
                color: Tune.accent
                opacity: 0.5 + 0.5 * Tune.heat[ray.index]
                antialiasing: true
            }
        }
    }
    ClippingRectangle {
        id: plate
        anchors.fill: parent
        radius: width / 2
        color: EnInk.card
        // the edge stays still and only the picture turns, so it is never jagged
        // the new cover comes over the old one, once it has been read
        Image { id: old; anchors.fill: parent; rotation: Tune.angle; sourceSize: Qt.size(336, 336); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Image {
            id: art
            anchors.fill: parent
            rotation: Tune.angle
            source: Tune.cover
            sourceSize: Qt.size(336, 336)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: 0
            onStatusChanged: if (status === Image.Ready) come.restart(); else { come.stop(); opacity = 0; }
        }
        NumberAnimation { id: come; target: art; property: "opacity"; from: 0; to: 1; duration: Prefs.ms(600); easing.type: Easing.InOutQuad; onFinished: old.source = art.source }
        // grooves
        Repeater {
            model: 4
            Rectangle {
                required property int index
                anchors.centerIn: parent
                width: root.face - 14 - index * 24
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(0, 0, 0, 0.22)
            }
        }
    }
    Rectangle {
        anchors.centerIn: parent
        width: 46
        height: 46
        radius: 23
        color: EnInk.ground
        border.width: 3
        border.color: Qt.rgba(0, 0, 0, 0.35)
        Glyph { visible: Tune.cover === ""; anchors.centerIn: parent; name: "music_note"; size: 22; ink: EnInk.fg3 }
        Rectangle { visible: Tune.cover !== ""; anchors.centerIn: parent; width: 12; height: 12; radius: 6; color: Tune.accent }
    }
}
