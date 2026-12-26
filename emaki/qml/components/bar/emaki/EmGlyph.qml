import QtQuick
import QtQuick.Shapes

// The player's signs, in one thin stroke: "previous", "play", "pause", "next".
Item {
    id: root
    signal clicked()
    property string sign: "play"
    property bool ringed: false
    readonly property var paths: ({
        previous: "M20 7L10 13L20 19ZM7 7V19",
        next: "M6 7L16 13L6 19ZM19 7V19",
        play: "M9 6L20 13L9 20Z",
        pause: "M9.5 7V19M16.5 7V19"
    })
    width: 40
    height: 40
    opacity: !enabled ? 0.3 : hover.hovered ? 1 : 0.8
    Rectangle { visible: root.ringed; anchors.fill: parent; radius: 20; color: "transparent"; border.width: 1; border.color: EmInk.soft }
    Shape {
        anchors.centerIn: parent
        width: 26
        height: 26
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: 1.4; strokeColor: EmInk.ink; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin; PathSvg { path: root.paths[root.sign] } }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.clicked() }
}
