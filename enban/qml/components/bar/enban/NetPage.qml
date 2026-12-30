import QtQuick
import shell.services as Ryoku
import Lithic

// The connection in the middle and what is known of it around, each thing tied
// to it by a thread. Wi-Fi and Bluetooth are two sets: one goes back into the
// middle and the other comes out.
Item {
    id: root
    property bool live: false
    property int tab: 0
    implicitWidth: 520
    implicitHeight: 444
    readonly property var springs: [core.spring, tabs.spring, side].concat(Array.from({ length: leaves.count }, (_, i) => leaves.itemAt(i)).filter(l => l).map(l => l.spring))
    readonly property point hub: Qt.point(implicitWidth / 2, 190)
    onLiveChanged: Ryoku.StatsFeed.setActive(root, live)
    Component.onDestruction: Ryoku.StatsFeed.setActive(root, false)
    signal stirred()

    function rate(bps) { return bps >= 1e6 ? (bps / 1e6).toFixed(1) + " MB/s" : Math.round((bps || 0) / 1e3) + " kB/s"; }
    readonly property var ap: Array.from(Ryoku.Network.accessPoints || []).find(a => a.active) || null
    readonly property bool wired: Ryoku.Network.kind === "ethernet" || Ryoku.Network.kind === "wired"
    readonly property bool joined: wired || (Ryoku.Network.activeSsid || "") !== ""
    readonly property var linked: Array.from(Ryoku.BluetoothPower.devices || []).filter(d => d.connected)
    readonly property var facts: [
        [
            { icon: "download", text: rate(Ryoku.StatsFeed.downBps), note: "Baja" },
            { icon: "upload", text: rate(Ryoku.StatsFeed.upBps), note: "Sube" },
            { icon: wired ? "lan" : "network_wifi", text: wired ? "Cable" : Math.round((Ryoku.Network.level || 0) * 100) + " %", note: wired ? "Conexión" : "Señal" },
            { icon: "lock", text: wired ? "Directa" : ap && ap.security ? String(ap.security).toUpperCase() : "Abierta", note: "Seguridad" },
            { icon: "vpn_key", text: Ryoku.Network.vpnActive ? Ryoku.Network.vpnName : "Sin VPN", note: "VPN" }
        ],
        linked.slice(0, 5).map(d => ({ icon: Ryoku.BtLink.glyphFor(d), text: Ryoku.BtLink.label(d), note: Ryoku.BtLink.batteryLevel(d) >= 0 ? "Batería " + Ryoku.BtLink.batteryLevel(d) + " %" : "Conectado" }))
    ]
    // around the middle, in the order they come; none falls on the tabs
    readonly property var spots: [[-162, -96], [150, -112], [166, 6], [104, 116], [-158, 78]]

    // what shows of this set comes out; what does not goes back
    function lead(late) {
        core.spring.send(1, late, 0.5, 0.72);
        tabs.spring.send(1, late + 0.1, 0.42, 0.86);
        side.send(tab, 0, 0.3, 1);
        for (let i = 0; i < 10; i++) {
            const mine = Math.floor(i / 5) === tab;
            const leaf = leaves.itemAt(i);
            if (mine)
                leaf.spring.send(1, late + 0.12 + (i % 5) * 0.045, 0.5, 0.76);
            else
                leaf.spring.send(0, (i % 5) * 0.012, 0.2, 1);
        }
    }
    function show(which) {
        if (which === tab)
            return;
        tab = which;
        lead(0.06);
        stirred();
    }
    function key(event) {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right)
            show(1 - tab);
        else
            return false;
        return true;
    }

    EnSpring { id: side; grain: 0.004 }
    FrameAnimation { id: sway; property real t: 0; running: root.live && !Lithic.reduceMotion; onTriggered: t += Math.min(0.05, frameTime) }

    Repeater {
        id: leaves
        model: 10
        Item {
            id: leaf
            required property int index
            readonly property EnSpring spring: EnSpring { grain: 0.002 }
            readonly property var fact: root.facts[Math.floor(index / 5)][index % 5] || null
            readonly property var spot: root.spots[index % 5]
            readonly property real far: Math.hypot(spot[0], spot[1])
            readonly property real out: spring.value
            x: root.hub.x
            y: root.hub.y
            visible: fact !== null && out > 0.01
            opacity: Math.max(0, Math.min(1, out * 1.6 - 0.3))
            ShaderEffect {
                // from the middle to the leaf; the ends are hidden by both
                property real time: sway.t
                property real seed: leaf.index * 1.7
                property vector2d size: Qt.vector2d(width, height)
                property color ink: EnInk.fg2
                width: Math.max(1, leaf.far * leaf.out)
                height: 24
                y: -12
                transformOrigin: Item.Left
                rotation: Math.atan2(leaf.spot[1], leaf.spot[0]) * 180 / Math.PI
                fragmentShader: "thread.frag.qsb"
            }
            Rectangle {
                x: leaf.spot[0] * leaf.out - width / 2
                y: leaf.spot[1] * leaf.out - height / 2
                width: Math.min(150, Math.max(words.implicitWidth, small.implicitWidth) + 50)
                height: 44
                radius: 14
                color: EnInk.field
                Glyph { x: 12; anchors.verticalCenter: parent.verticalCenter; name: leaf.fact ? leaf.fact.icon : ""; size: 19; filled: true; ink: EnInk.sel }
                EnText { id: words; x: 38; y: 6; width: parent.width - 48; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: leaf.fact ? leaf.fact.text : "" }
                EnTag { id: small; x: 38; y: 24; width: parent.width - 48; text: leaf.fact ? leaf.fact.note : "" }
            }
        }
    }

    Item {
        id: core
        readonly property EnSpring spring: EnSpring { grain: 0.002 }
        x: root.hub.x - 64
        y: root.hub.y - 64
        width: 128
        height: 128
        scale: 0.6 + 0.4 * spring.value
        opacity: Math.max(0, Math.min(1, spring.value * 1.4))
        visible: spring.value > 0.01
        Rectangle { anchors.centerIn: parent; width: 148; height: 148; radius: 74; color: Qt.tint(EnInk.ground, Qt.alpha(EnInk.sel, 0.16)) }
        Rectangle { anchors.fill: parent; radius: 64; color: EnInk.sel }
        component Heart: Column {
            property string icon
            property string text
            property string note
            anchors.centerIn: parent
            width: 104
            spacing: 1
            Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: parent.icon; size: 32; filled: true; ink: EnInk.inkOnSel }
            EnText { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.weight: Font.Bold; color: EnInk.inkOnSel; text: parent.text }
            EnTag { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: EnInk.inkOnSel; text: parent.note }
        }
        Heart { opacity: Math.max(0, 1 - side.value * 2); icon: root.wired ? "lan" : root.joined ? "wifi" : "wifi_off"; text: root.wired ? "Cable" : Ryoku.Network.activeSsid || "Sin conexión"; note: root.joined ? "Conectado" : "Elige una red" }
        Heart { opacity: Math.max(0, side.value * 2 - 1); icon: "bluetooth"; text: root.linked.length === 1 ? "1 equipo" : root.linked.length + " equipos"; note: root.linked.length > 0 ? "Conectados" : "Nada conectado" }
    }

    Piece {
        id: tabs
        x: (root.implicitWidth - 260) / 2
        y: root.implicitHeight - 62
        width: 260
        height: 40
        Rectangle { anchors.fill: parent; radius: 14; color: EnInk.field }
        Rectangle { x: 4 + 126 * side.value; y: 4; width: 126; height: 32; radius: 11; color: EnInk.sel }
        Repeater {
            model: ["Wi-Fi", "Bluetooth"]
            Item {
                id: choice
                required property int index
                required property string modelData
                objectName: "red-" + index
                x: 4 + 126 * index
                y: 4
                width: 126
                height: 32
                EnText { anchors.centerIn: parent; font.weight: Font.DemiBold; color: Math.abs(side.value - choice.index) < 0.5 ? EnInk.inkOnSel : EnInk.fg2; text: choice.modelData }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.show(choice.index) }
            }
        }
    }
}
