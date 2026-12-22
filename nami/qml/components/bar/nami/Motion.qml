pragma Singleton
import QtQuick
import Quickshell

// Nami's motion tokens: one family of curves and timings so every part of the
// bar moves the same way. Spatial motion (size, position) settles with a small,
// soft overshoot unless the bounce setting is off; effects (colour, opacity)
// never overshoot. The speed setting scales every duration.
Singleton {
    readonly property real k: Prefs.s.speed === "slow" ? 1.4 : Prefs.s.speed === "fast" ? 0.7 : 1.0
    readonly property bool bounce: Prefs.s.bounce
    // size and position: gentle overshoot, then settle
    readonly property var spatial: bounce ? [0.32, 1.28, 0.40, 1.0, 1, 1] : [0.05, 0.7, 0.1, 1.0, 1, 1]
    readonly property int spatialMs: Math.round((bounce ? 460 : 400) * k)
    // faster spatial for small things (workspace dots)
    readonly property var spatialFast: bounce ? [0.30, 1.35, 0.38, 1.0, 1, 1] : [0.05, 0.7, 0.1, 1.0, 1, 1]
    readonly property int spatialFastMs: Math.round(340 * k)
    // colour and opacity
    readonly property var effects: [0.30, 0.80, 0.30, 1.0, 1, 1]
    readonly property int effectsMs: Math.round(180 * k)
    // things that leave
    readonly property var exit: [0.30, 0.0, 0.80, 0.15, 1, 1]
    readonly property int exitMs: Math.round(160 * k)
}
