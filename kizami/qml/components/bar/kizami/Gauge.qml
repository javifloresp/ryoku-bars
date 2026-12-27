import QtQuick
import Lithic

// A ruler that measures: the ticks up to `part` are lit, and with `crest` the
// ones by the mark stand taller. It only draws when the measure changes.
Item {
    id: root
    property real part: 1
    property real step: 8
    property real low: 3
    property real tall: 6
    property real crest: 0
    property color ink: Lithic.gold
    property color rest: Lithic.vein
    readonly property int marks: Math.floor(width / step) + 1
    readonly property real at: Math.max(0, Math.min(1, part)) * (marks - 1) * step
    Repeater {
        model: root.marks
        Rectangle {
            required property int index
            readonly property bool on: root.part > 0 && x <= root.at + 0.01
            x: index * root.step
            y: root.height - height
            width: 1
            height: (index % 5 ? root.low : root.tall) + (root.crest > 0 ? root.crest * Math.exp(-Math.pow((x - root.at) / 9, 2)) : 0)
            color: on ? root.ink : root.rest
        }
    }
}
