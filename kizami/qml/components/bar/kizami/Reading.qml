import QtQuick
import Lithic

// A figure with its printed label above and, if asked, a blade below.
Column {
    id: root
    property string tag: ""
    property string value: ""
    property string extra: ""
    property bool hot: false
    // 0 to 100; below 0 there is no blade
    property real blade: -1
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    spacing: 1

    Tag { text: root.tag; height: 10 }
    Row {
        spacing: 4
        Text {
            text: root.value
            color: root.hot ? Lithic.amber : Lithic.fg
            font.family: Lithic.font.sans
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
            height: 15
        }
        Text {
            visible: root.extra !== ""
            text: root.extra
            color: root.hot ? Lithic.amber : Lithic.fg2
            font.family: Lithic.font.sans
            font.pixelSize: 13
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
            height: 15
        }
    }
    Blade {
        visible: root.blade >= 0
        width: 38
        height: 3
        fraction: Math.max(0, Math.min(1, root.blade / 100))
        fill: root.hot ? Lithic.amber : Lithic.fg2
        Behavior on fraction { NumberAnimation { duration: Prefs.ms(280); easing.type: Easing.BezierSpline; easing.bezierCurve: Lithic.curve } }
    }
}
