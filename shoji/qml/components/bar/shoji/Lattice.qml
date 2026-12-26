import QtQuick

ShaderEffect {
    property real flip: 0
    readonly property vector2d size: Qt.vector2d(width, height)
    readonly property vector4d lv0: Heard.lv0
    readonly property vector4d lv1: Heard.lv1
    readonly property vector4d lv2: Heard.lv2
    readonly property vector4d lv3: Heard.lv3
    readonly property color tint: SjInk.sel
    readonly property color vein: SjInk.lift
    fragmentShader: Qt.resolvedUrl("lattice.frag.qsb")
    property bool counted: false
    function count(on) {
        if (on !== counted) {
            counted = on;
            Heard.users += on ? 1 : -1;
        }
    }
    onVisibleChanged: count(visible)
    Component.onCompleted: count(visible)
    Component.onDestruction: count(false)
}
