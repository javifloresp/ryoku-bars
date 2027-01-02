import QtQuick
import Lithic

// The volume, the microphone and the brightness: a line at the bottom.
Item {
    id: root
    // what Ryoku's window gives and reads
    property string kind: "volume"
    property var screen: null
    property real us: 1
    property bool shown: false
    property real value: 0
    property real maxValue: 1
    property bool muted: false
    property string icon: ""
    property url iconSource
    property string label: ""
    readonly property string placement: "bottom"
    readonly property real reveal: come
    implicitWidth: 304 * us
    implicitHeight: 76 * us

    // Ryoku hides it after a second; it stays a little longer
    property bool up: false
    function follow() {
        linger.stop();
        if (shown)
            up = true;
        else if (up)
            linger.start();
    }
    onShownChanged: follow()
    Component.onCompleted: follow()
    Timer { id: linger; interval: 400; onTriggered: root.up = false }

    property real come: 0
    onUpChanged: {
        grow.stop();
        grow.to = up ? 1 : 0;
        grow.duration = Prefs.ms(up ? 260 : 240);
        grow.easing.type = up ? Easing.OutCubic : Easing.InCubic;
        grow.start();
    }
    NumberAnimation { id: grow; target: root; property: "come" }

    readonly property bool off: kind !== "brightness" && (muted || Math.round(value * 100) === 0)
    property real level: Math.max(0, Math.min(1, value / Math.max(0.01, maxValue)))
    Behavior on level { enabled: root.come > 0; NumberAnimation { duration: Prefs.ms(110); easing.type: Easing.OutCubic } }

    Rectangle {
        x: 6 * root.us
        y: 6 * root.us + 14 * (1 - root.come)
        width: 292
        height: 60
        transformOrigin: Item.TopLeft
        scale: root.us
        visible: root.come > 0
        opacity: Math.min(1, root.come * 1.6)
        radius: Math.max(6, Prefs.s.corner)
        color: WkInk.ground
        border { width: 1; color: Qt.alpha(WkInk.lift, 0.6) }
        Rectangle {
            x: 10; y: 10; width: 40; height: 40; radius: 6
            color: root.off ? WkInk.field : WkInk.tint
            Glyph { anchors.centerIn: parent; size: 22; filled: true; ink: root.off ? WkInk.fg3 : WkInk.sel; name: root.kind === "brightness" ? "light_mode" : root.kind === "mic" ? (root.off ? "mic_off" : "mic") : root.off ? "volume_off" : "volume_up" }
        }
        WkLine { x: 64; width: 154; anchors.verticalCenter: parent.verticalCenter; part: root.off ? 0 : root.level }
        WkText { x: 224; width: 58; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.off ? 12 : 17; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.off ? "Silencio" : Math.round(root.value * 100) + "%" }
    }
}
