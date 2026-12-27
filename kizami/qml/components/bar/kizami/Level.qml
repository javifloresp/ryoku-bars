import QtQuick
import Lithic

// The volume, the microphone and the brightness: two short beams at the bottom,
// with a ruler whose mark stops at the level.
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

    Splice {
        id: slab
        x: 6 * root.us
        y: 6 * root.us + 14 * (1 - root.come)
        width: 292
        height: 62
        transformOrigin: Item.TopLeft
        scale: root.us
        visible: root.come > 0
        opacity: Math.min(1, root.come * 1.6)
        joined: root.come
        block: Glyph { x: 14; y: slab.mid - 7; size: 24; ink: root.off ? Lithic.fg3 : Lithic.goldInk; name: root.kind === "brightness" ? "light_mode" : root.kind === "mic" ? (root.off ? "mic_off" : "mic") : root.off ? "volume_off" : "volume_up" }
        Gauge { id: rule; x: slab.clear; y: 15; width: 120; height: 25; step: 4; low: 7; tall: 13; crest: root.off ? 0 : 9; part: root.off ? 0 : root.level; ink: Lithic.fg; rest: Lithic.mix(Lithic.vein, Lithic.fg3, 0.3) }
        // the mark, on the tick it reads
        Rectangle { visible: !root.off; x: rule.x + rule.at; y: 12; width: 1; height: 31; color: Lithic.gold }
        Rectangle { visible: !root.off; x: rule.x + rule.at - 2; y: 9; width: 5; height: 5; rotation: 45; color: Lithic.gold; antialiasing: true }
        Text {
            x: 222
            width: 62
            y: Math.round((slab.height - slab.drop - height) / 2)
            horizontalAlignment: Text.AlignHCenter
            color: root.off ? Lithic.fg2 : Lithic.fg
            font.family: Lithic.font.sans
            font.pixelSize: root.off ? 13 : 19
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            renderType: Text.NativeRendering
            text: root.off ? "Silencio" : Math.round(root.value * 100) + "%"
        }
    }
}
