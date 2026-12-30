import QtQuick

// A part of a page that comes in on its own: it rises into place as it shows.
Item {
    id: root
    property real rise: 16
    property alias at: spring.value
    readonly property EnSpring spring: EnSpring { id: spring; grain: 0.002 }
    opacity: Math.max(0, Math.min(1, spring.value))
    visible: spring.value > 0.004
    transform: Translate { y: root.rise * (1 - spring.value) }
}
