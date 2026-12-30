import QtQuick

// A value that goes to another as a spring would. It keeps its speed when it is
// sent elsewhere halfway, so a change of mind bends the movement instead of
// starting it over. The position comes from the exact solution for the time that
// went by, so it looks the same at 60 or at 144 frames.
QtObject {
    id: root
    property real value: 0
    property real to: 0
    property real speed: 0
    // seconds of one swing, and how soon it stops: 1 does not go past the end
    property real response: 0.4
    property real damping: 1
    // closer than this it is there
    property real grain: 0.25
    // seconds it holds still before it starts, only from rest
    property real wait: 0
    readonly property bool still: value === to && speed === 0

    function snap() { speed = 0; value = to; }
    function send(where, late, swing, stop) {
        wait = speed === 0 ? late : 0;
        response = swing;
        damping = stop;
        to = where;
    }
    function step(dt) {
        if (still)
            return;
        if (wait > 0) {
            wait -= dt;
            return;
        }
        const w = 2 * Math.PI / response, z = Math.min(1, damping), d = value - to, v = speed, e = Math.exp(-z * w * dt);
        let nd, nv;
        if (z < 1) {
            const q = w * Math.sqrt(1 - z * z), c = Math.cos(q * dt), s = Math.sin(q * dt);
            nd = e * (d * c + (v + z * w * d) / q * s);
            nv = e * (v * c - (z * w * v + w * w * d) / q * s);
        } else {
            nd = e * (d + (v + w * d) * dt);
            nv = e * (v - (v + w * d) * w * dt);
        }
        if (Math.abs(nd) < grain && Math.abs(nv) < grain * 24) {
            snap();
            return;
        }
        speed = nv;
        value = to + nd;
    }
}
