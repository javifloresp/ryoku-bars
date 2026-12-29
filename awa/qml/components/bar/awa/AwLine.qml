import QtQuick

// A measure as a round bar.
Item {
    id: root
    property real part: 0
    property bool alarm: false
    property color ink: AwInk.sel
    implicitHeight: 5
    Rectangle { width: parent.width; height: 5; radius: 2.5; color: AwInk.lift }
    Rectangle {
        readonly property real full: Math.max(0, Math.min(1, root.part || 0))
        visible: full > 0
        width: Math.max(5, parent.width * full)
        height: 5
        radius: 2.5
        color: root.alarm ? AwInk.amber : root.ink
    }
}
