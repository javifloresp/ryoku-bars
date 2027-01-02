import QtQuick
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// The network: the cable, and the Wi-Fi with what is in reach. A saved or open
// network joins with a press; one that needs a password opens in Ryoku Settings.
Column {
    id: root
    signal done()
    spacing: 10
    property int call: -1
    property string joining: ""
    property string failed: ""
    readonly property bool radio: Ryoku.Network.wifiRadio
    readonly property var nets: {
        const best = ({});
        for (const ap of Ryoku.Network.accessPoints || []) {
            if (!ap || !ap.ssid || ap.active || ap.ssid === Ryoku.Network.activeSsid)
                continue;
            const had = best[ap.ssid], saved = ap.saved === true || had !== undefined && had.saved;
            best[ap.ssid] = Object.assign({}, had && had.strength >= ap.strength ? had : ap, { saved: saved });
        }
        return Object.values(best).sort((a, b) => (b.saved ? 1 : 0) - (a.saved ? 1 : 0) || (b.strength || 0) - (a.strength || 0)).slice(0, 7);
    }
    onVisibleChanged: if (visible) failed = ""
    // it looks for networks once the window has stopped
    Timer { interval: 600; running: root.visible; onTriggered: if (root.radio) Ryoku.Network.refresh() }

    function bars(strength) { return strength > 66 ? "wifi" : strength > 33 ? "wifi_2_bar" : "wifi_1_bar"; }
    function unlocked(ap) { const s = String(ap.security || "").toLowerCase(); return s === "" || s === "none"; }
    function join(ap) {
        if (!ap.saved && !root.unlocked(ap) || String(ap.security) === "Enterprise" && !ap.saved) {
            root.done();
            Bus.run("hub open network");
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

    WkRow { visible: Ryoku.Network.kind === "ethernet"; lit: true; icon: "lan"; title: "Cable"; note: "Conectado"; onClicked: { root.done(); Bus.run("hub open network"); } }
    WkSwitch { visible: Ryoku.Network.wifiPresent; title: "Wi‑Fi"; on: root.radio; onToggled: Ryoku.Toggles.toggleWifi() }
    Column {
        visible: Ryoku.Network.wifiPresent && root.radio
        width: parent.width
        spacing: 2
        WkRow { visible: Ryoku.Network.activeSsid !== ""; lit: true; icon: root.bars(Ryoku.Network.level * 100); title: Ryoku.Network.activeSsid; note: "Conectado"; side: "Desconectar"; onClicked: Ryoku.Network.disconnectWifi() }
        Repeater {
            model: root.nets
            WkRow {
                required property var modelData
                icon: root.bars(modelData.strength || 0)
                title: modelData.ssid
                alarm: root.failed === modelData.ssid
                note: root.joining === modelData.ssid ? "Conectando…" : alarm ? "No se pudo conectar" : modelData.saved ? "Guardada" : root.unlocked(modelData) ? "Abierta" : "Pide contraseña"
                onClicked: root.join(modelData)
            }
        }
        WkText { visible: root.nets.length === 0 && Ryoku.Network.activeSsid === ""; quiet: true; height: 40; verticalAlignment: Text.AlignVCenter; text: "Buscando redes…" }
    }
    WkText { visible: Ryoku.Network.wifiPresent && !root.radio; quiet: true; text: "El Wi‑Fi está apagado" }
    WkPress { text: "Más opciones"; onClicked: { root.done(); Bus.run("hub open network"); } }
}
