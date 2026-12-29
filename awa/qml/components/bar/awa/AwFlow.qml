import QtQuick
import Quickshell.Widgets
import Lithic

// The network's traffic: what comes in above the line, what goes out below.
ClippingRectangle {
    id: root
    property bool calm: false
    property real down: 0
    property real up: 0
    property var downPast: []
    property var upPast: []
    radius: 16
    color: AwInk.card
    readonly property real most: Math.max(65536, ...Array.from(downPast || []).map(Number), ...Array.from(upPast || []).map(Number))
    readonly property real middle: Math.round(58 + (height - 58) * 0.52)
    function rate(bps) { return bps >= 1048576 ? (bps / 1048576).toFixed(1) + " MB/s" : Math.round(bps / 1024) + " kB/s"; }
    AwGraph { y: 58; width: parent.width; height: root.middle - 58; calm: root.calm; values: root.downPast; most: root.most }
    AwGraph { y: root.middle + 1; width: parent.width; height: root.height - root.middle - 1; under: true; calm: root.calm; values: root.upPast; most: root.most; ink: AwInk.amber }
    Repeater {
        model: [["arrow_downward", "Baja", root.down, AwInk.sel], ["arrow_upward", "Sube", root.up, AwInk.amber]]
        Item {
            id: way
            required property var modelData
            required property int index
            x: 16 + index * (root.width - 24) / 2
            y: 12
            AwBadge { y: 3; width: 32; height: 32; radius: 11; icon: way.modelData[0]; ink: way.modelData[3] }
            Column { x: 42; AwTag { text: way.modelData[1] } AwText { font.pixelSize: 15; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: root.rate(way.modelData[2]) } }
        }
    }
}
