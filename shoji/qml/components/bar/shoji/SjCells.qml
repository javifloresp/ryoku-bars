import QtQuick

// A measure in panes of light: each one goes on or off by itself.
Grid {
    id: root
    property int cells: 20
    property real part: 0
    property real side: 14
    property real tall: side
    property real corner: 4
    property bool alarm: false
    readonly property real full: Math.max(0, Math.min(1, part || 0)) * cells
    spacing: 3
    Repeater {
        model: root.cells
        Rectangle {
            required property int index
            // they fill column by column, from below
            readonly property int order: root.rows > 1 ? (index % root.columns) * root.rows + root.rows - 1 - Math.floor(index / root.columns) : index
            readonly property bool on: root.full >= order + 0.5
            width: root.side
            height: root.tall
            radius: root.corner
            color: on ? (root.alarm ? SjInk.amber : SjInk.sel) : SjInk.field
            Behavior on color { ColorAnimation { duration: Prefs.ms(140) } }
        }
    }
}
