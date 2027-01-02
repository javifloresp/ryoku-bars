import QtQuick

// A line that follows the press.
Item {
    id: root
    signal moved(real part)
    property alias part: line.part
    property alias ink: line.ink
    height: 20
    WkLine { id: line; anchors.verticalCenter: parent.verticalCenter; width: parent.width }
    MouseArea {
        anchors.fill: parent
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        function go(x) { root.moved(Math.max(0, Math.min(1, x / width))); }
        onPressed: mouse => go(mouse.x)
        onPositionChanged: mouse => { if (pressed) go(mouse.x); }
    }
}
