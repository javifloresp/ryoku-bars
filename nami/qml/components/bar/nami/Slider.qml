import QtQuick
import shell.services as Ryoku

// A thick rounded slider with an icon inside the filled part. value is 0..1;
// moved(v) fires while dragging or clicking, and the wheel steps it.
Item {
    id: root
    property real value: 0
    property string icon: ""
    property real step: 0.05
    signal moved(real v)
    signal iconClicked()

    implicitHeight: 40

    readonly property real shown: drag.active || tap.pressed ? dragValue : value
    property real dragValue: 0

    function valueAt(x) {
        return Math.max(0, Math.min(1, x / width));
    }

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Prefs.card
    }
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(height, root.width * root.shown)
        radius: height / 2
        color: Ryoku.Theme.primary
        Behavior on width {
            enabled: !drag.active
            NumberAnimation {
                duration: Motion.effectsMs
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.effects
            }
        }
    }
    Glyph {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        size: 18
        filled: true
        color: Ryoku.Theme.onPrimary
        TapHandler { onTapped: root.iconClicked() }
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(root.shown * 100) + "%"
        color: Ryoku.Theme.onSurfaceVariant
        font.family: Ryoku.Theme.fontPrimary
        font.pixelSize: 12
        font.features: { "tnum": 1 }
    }

    TapHandler {
        id: tap
        onPressedChanged: if (pressed) { root.dragValue = root.valueAt(point.position.x); root.moved(root.dragValue); }
    }
    DragHandler {
        id: drag
        target: null
        xAxis.enabled: true
        yAxis.enabled: false
        onCentroidChanged: if (active) { root.dragValue = root.valueAt(centroid.position.x); root.moved(root.dragValue); }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? root.step : -root.step))))
    }
}
