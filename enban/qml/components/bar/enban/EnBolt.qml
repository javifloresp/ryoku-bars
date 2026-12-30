import QtQuick

// A bolt that runs through the tops of the bands, crackles and burns out.
// It draws only while it lives; its age is stepped from outside.
ShaderEffect {
    id: root
    // the tops it goes through, in pixels from the top of the tracks
    property var tops: new Array(10).fill(0)
    property real age: 9
    // seconds to cross, and to burn out after that or once it is cut
    readonly property real cross: 0.4
    readonly property real burn: 0.28
    property real cut: cross
    readonly property real run: Math.min(age, cut) / cross
    readonly property bool alive: age < cut + burn
    function strike(where) { tops = where; cut = cross; age = 0; }
    // another one comes: it stays where it got to and goes out
    function drop() { cut = Math.min(cut, age); }

    readonly property real pad: 24
    property real edge: pad
    property vector2d size: Qt.vector2d(width, height)
    property real head: run
    property real fade: Math.max(0, Math.min(1, 1 - (age - cut) / burn))
    // it takes another shape some 30 times a second
    property real seed: Math.floor(age * 30)
    property vector4d topsA: Qt.vector4d(tops[0], tops[1], tops[2], tops[3])
    property vector4d topsB: Qt.vector4d(tops[4], tops[5], tops[6], tops[7])
    property vector2d topsC: Qt.vector2d(tops[8], tops[9])
    property color ink: EnInk.sel
    visible: alive
    fragmentShader: "bolt.frag.qsb"
}
