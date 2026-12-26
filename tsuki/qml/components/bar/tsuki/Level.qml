import QtQuick
import Lithic

// The volume, the microphone and the brightness: a small hole at the bottom
// whose ring of light goes round up to the level.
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
    implicitWidth: 220 * us
    implicitHeight: 220 * us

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

    Item {
        width: 220
        height: 220
        transformOrigin: Item.TopLeft
        scale: root.us
        visible: root.come > 0
        Item {
            anchors.fill: parent
            scale: 0.3 + 0.7 * root.come
            opacity: Math.min(1, root.come * 2)
            TsRing { anchors.fill: parent; level: root.off ? 0 : root.level }
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 74; size: 26; ink: root.off ? TsInk.fg3 : TsInk.sel; name: root.kind === "brightness" ? "light_mode" : root.kind === "mic" ? (root.off ? "mic_off" : "mic") : root.off ? "volume_off" : "volume_up" }
            TsText { width: parent.width; y: 106; horizontalAlignment: Text.AlignHCenter; font.pixelSize: root.off ? 16 : 26; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.off ? "Silencio" : Math.round(root.value * 100) + "%" }
        }
    }
}
