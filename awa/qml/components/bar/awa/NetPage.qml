import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons
import Lithic

// The connection with its traffic, the networks in reach, and the Bluetooth
// devices by name. What needs a password or a new pairing opens in Ryoku Settings.
Item {
    id: root
    signal leave(var then)
    property bool live: false
    property bool calm: false
    readonly property var hints: (Ryoku.Network.wifiPresent ? [["W", "Wi‑Fi"]] : []).concat(Ryoku.BluetoothPower.available ? [["B", "Bluetooth"]] : [])
    implicitWidth: 860
    implicitHeight: 440
    function key(event) {
        if (event.key === Qt.Key_W && Ryoku.Network.wifiPresent)
            Ryoku.Toggles.toggleWifi();
        else if (event.key === Qt.Key_B && Ryoku.BluetoothPower.available)
            Ryoku.Toggles.toggleBt();
        else
            return false;
        return true;
    }

    property int call: -1
    property string joining: ""
    property string failed: ""
    readonly property bool wired: Ryoku.Network.kind === "ethernet"
    readonly property bool radio: Ryoku.Network.wifiRadio
    readonly property bool joined: Ryoku.Network.activeSsid !== ""
    readonly property var nets: {
        const best = ({});
        for (const ap of Ryoku.Network.accessPoints || []) {
            if (!ap || !ap.ssid || ap.active || ap.ssid === Ryoku.Network.activeSsid)
                continue;
            const had = best[ap.ssid], saved = ap.saved === true || had !== undefined && had.saved;
            best[ap.ssid] = Object.assign({}, had && had.strength >= ap.strength ? had : ap, { saved: saved });
        }
        return Object.values(best).sort((a, b) => (b.saved ? 1 : 0) - (a.saved ? 1 : 0) || (b.strength || 0) - (a.strength || 0)).slice(0, 12);
    }
    onLiveChanged: { if (live) failed = ""; Ryoku.StatsFeed.setActive(root, live); }
    Component.onDestruction: Ryoku.StatsFeed.setActive(root, false)
    // it looks for networks once the island is still
    onCalmChanged: if (live && calm && radio) Ryoku.Network.refresh()

    // while closed the page keeps the last traffic it showed
    component Reading: Binding { target: now; when: root.live; restoreMode: Binding.RestoreNone }
    QtObject { id: now; property real down: 0; property real up: 0; property var downPast: []; property var upPast: [] }
    Reading { property: "down"; value: Ryoku.StatsFeed.downBps }
    Reading { property: "up"; value: Ryoku.StatsFeed.upBps }
    Reading { property: "downPast"; value: Ryoku.StatsFeed.netDownHist }
    Reading { property: "upPast"; value: Ryoku.StatsFeed.netUpHist }

    function bars(strength) { return strength > 66 ? "wifi" : strength > 33 ? "wifi_2_bar" : "wifi_1_bar"; }
    function unlocked(ap) { const s = String(ap.security || "").toLowerCase(); return s === "" || s === "none"; }
    function join(ap) {
        if (!ap.saved && !root.unlocked(ap) || String(ap.security) === "Enterprise" && !ap.saved) {
            root.leave(() => Bus.run("hub open network"));
            return;
        }
        root.failed = "";
        root.joining = ap.ssid;
        root.call = Ryoku.Network.connectWifi(ap.ssid, "", ap.bssid || "", false);
    }
    Connections {
        target: Ryoku.Network
        function onReplied(id, ok, error) {
            if (id !== root.call)
                return;
            if (!ok)
                root.failed = root.joining;
            root.joining = "";
        }
    }

    AwCard {
        width: 424
        height: 76
        AwBadge { x: 16; y: 16; width: 44; height: 44; icon: root.wired ? "lan" : root.joined ? root.bars(Ryoku.Network.level * 100) : "wifi_off"; ink: root.wired || root.joined ? AwInk.sel : AwInk.amber }
        Column {
            x: 76
            width: parent.width - 96 - more.width
            anchors.verticalCenter: parent.verticalCenter
            AwText { width: parent.width; font.pixelSize: 18; font.weight: Font.Bold; text: root.wired ? "Cable" : Ryoku.Network.activeSsid || "Sin conexión" }
            AwText { width: parent.width; font.pixelSize: 12; color: AwInk.fg2; text: [root.wired ? "Conectado" : root.joined ? "Señal " + Math.round(Ryoku.Network.level * 100) + "%" : root.radio ? "Elige una red" : "El Wi‑Fi está apagado", Ryoku.Network.vpnActive ? "VPN " + Ryoku.Network.vpnName : ""].filter(s => s).join(" · ") }
        }
        AwPress { id: more; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; height: 30; text: "Opciones"; onClicked: root.leave(() => Bus.run("hub open network")) }
    }
    AwFlow { y: 88; width: 424; height: Ryoku.Network.wifiPresent ? 128 : 352; calm: root.calm; down: now.down; up: now.up; downPast: now.downPast; upPast: now.upPast }
    AwCard {
        visible: Ryoku.Network.wifiPresent
        y: 228
        width: 424
        height: 212
        AwSwitch { x: 18; y: 12; width: parent.width - 36; title: "Wi‑Fi"; on: root.radio; onToggled: Ryoku.Toggles.toggleWifi() }
        AwText { visible: !root.radio || root.nets.length === 0; x: 18; y: 56; quiet: true; text: !root.radio ? "Enciéndelo para ver las redes" : "Buscando redes" }
        ListView {
            visible: root.radio
            x: 8
            y: 48
            width: parent.width - 16
            height: parent.height - 56
            clip: true
            spacing: 2
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            model: root.nets
            delegate: AwRow {
                required property var modelData
                objectName: "red-" + modelData.ssid
                width: ListView.view.width
                icon: root.bars(modelData.strength || 0)
                title: modelData.ssid
                alarm: root.failed === modelData.ssid
                note: root.joining === modelData.ssid ? "Conectando" : alarm ? "No se pudo conectar" : modelData.saved ? "Guardada" : root.unlocked(modelData) ? "Abierta" : "Pide contraseña"
                side: Math.round(modelData.strength || 0) + "%"
                onClicked: root.join(modelData)
            }
        }
    }

    AwCard {
        id: bt
        x: 436
        width: 424
        height: 440
        readonly property bool on: Ryoku.Toggles.btOn
        readonly property var saved: Array.from(Ryoku.BluetoothPower.devices || []).filter(d => Ryoku.BtLink.isSaved(d) || d.connected).sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0))
        readonly property int joined: saved.filter(d => d.connected).length
        // BtLink names its signs in the shell's own set
        readonly property var signs: ({ gamepad: "sports_esports", phone: "smartphone" })
        AwSwitch { x: 18; y: 12; width: parent.width - 36; title: "Bluetooth"; switchable: Ryoku.BluetoothPower.available; on: bt.on; onToggled: Ryoku.Toggles.toggleBt() }
        AwTag { x: 18; y: 40; text: !Ryoku.BluetoothPower.available ? "Este equipo no tiene" : !bt.on ? "Apagado" : bt.joined === 0 ? "Nada conectado" : bt.joined === 1 ? "1 equipo conectado" : bt.joined + " equipos conectados" }
        ListView {
            visible: bt.on
            x: 12
            y: 68
            width: parent.width - 24
            height: parent.height - 68 - 56
            clip: true
            spacing: 8
            interactive: contentHeight > height + 1
            boundsBehavior: Flickable.StopAtBounds
            model: bt.saved
            delegate: Rectangle {
                id: device
                required property var modelData
                readonly property string busy: Ryoku.BtLink.progress(modelData)
                readonly property string sign: Ryoku.BtLink.glyphFor(modelData)
                readonly property int charge: Ryoku.BtLink.batteryLevel(modelData)
                width: ListView.view.width
                height: 64
                radius: 14
                color: modelData.connected ? AwInk.tint : over.hovered ? AwInk.lift : AwInk.field
                Behavior on color { ColorAnimation { duration: Prefs.ms(130) } }
                AwBadge { x: 12; anchors.verticalCenter: parent.verticalCenter; icon: bt.signs[device.sign] || device.sign; ink: device.modelData.connected ? AwInk.sel : AwInk.fg3 }
                Column {
                    x: 66
                    width: parent.width - 66 - 118
                    anchors.verticalCenter: parent.verticalCenter
                    AwText { width: parent.width; font.weight: Font.DemiBold; text: Ryoku.BtLink.label(device.modelData) }
                    AwTag { width: parent.width; color: AwInk.fg2; text: device.busy || (device.modelData.connected ? "Conectado" : "Guardado, presiona para conectar") }
                }
                Column {
                    visible: device.charge >= 0
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    width: 84
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    AwText { anchors.right: parent.right; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; color: device.charge <= 20 ? AwInk.amber : AwInk.fg; text: device.charge + "%" }
                    AwLine { width: parent.width; part: device.charge / 100; alarm: device.charge <= 20 }
                }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    enabled: device.busy === ""
                    gesturePolicy: TapHandler.ReleaseWithinBounds
                    onTapped: {
                        if (device.modelData.connected)
                            Ryoku.BtLink.act(device.modelData, "disconnect");
                        else
                            Quickshell.execDetached(Ryoku.BtLink.linkCommand(device.modelData.address, null));
                    }
                }
            }
        }
        AwText { visible: bt.on && bt.saved.length === 0; x: 18; y: 72; quiet: true; text: "No hay equipos guardados" }
        AwPress { visible: Ryoku.BluetoothPower.available; x: 12; y: parent.height - 44; height: 32; text: "Emparejar otro"; onClicked: root.leave(() => Bus.run("hub open bluetooth")) }
    }
}
