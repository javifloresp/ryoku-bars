import QtQuick

// A measure as one thin stroke of ink.
Item {
    id: root
    property real part: 0
    property bool alarm: false
    implicitHeight: 2
    Rectangle { width: parent.width; height: 1; y: 0.5; color: EmInk.line }
    Rectangle {
        width: parent.width * Math.max(0, Math.min(1, root.part || 0))
        height: 2
        color: root.alarm ? EmInk.alarm : EmInk.ink
    }
}
