import QtQuick

// The volume and the brightness: a small sheet at the bottom where the ensō is
// painted up to the level. Then it burns from its rim inwards.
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
    implicitWidth: 262 * us
    implicitHeight: 262 * us

    // Ryoku hides it after a second; paper takes half a second more to go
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
    Timer { id: linger; interval: 500; onTriggered: root.up = false }

    property real come: 0
    onUpChanged: {
        paper.stop();
        paper.to = up ? 1 : 0;
        paper.duration = Prefs.ms(up ? 240 : 600);
        paper.easing.type = up ? Easing.OutCubic : Easing.Linear;
        paper.start();
    }
    NumberAnimation { id: paper; target: root; property: "come" }

    readonly property bool off: kind !== "brightness" && (muted || Math.round(value * 100) === 0)
    property real level: Math.max(0, Math.min(1, value / Math.max(0.01, maxValue)))
    Behavior on level { enabled: root.come > 0; NumberAnimation { duration: Prefs.ms(110); easing.type: Easing.OutCubic } }

    Item {
        width: 262
        height: 262
        transformOrigin: Item.TopLeft
        scale: root.us
        visible: root.come > 0
        Burn {
            anchors.fill: parent
            sheet: Qt.rect(36, 36, 190, 190)
            radial: 1
            front: root.come * 164 - 14
            hot: root.up ? 0.3 : 1
            moving: root.come > 0
        }
        Item {
            anchors.fill: parent
            opacity: root.come > (root.up ? 0.5 : 0.78) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Prefs.ms(120) } }
            Enso { id: stroke; width: 146; height: 146; visible: false }
            ShaderEffect {
                x: 58
                y: 58
                width: 146
                height: 146
                property var source: stroke
                property real level: root.level
                property real lit: root.off ? 0.25 : 1
                fragmentShader: Qt.resolvedUrl("ring.frag.qsb")
            }
            EmKanji { width: parent.width; y: 88; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 36; text: root.kind === "brightness" ? "光" : root.off ? "黙" : root.kind === "mic" ? "声" : "音" }
            EmText { width: parent.width; y: 135; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 15; text: root.off ? "Silencio" : Math.round(root.value * 100) + " %" }
        }
    }
}
