import QtQuick
import Quickshell
import shell.services as Ryoku
import Ryoku.Ui.Singletons

// Bluetooth: the switch and the saved devices; press one to connect it or let
// it go. New devices are paired in Ryoku Settings.
Column {
    id: root
    signal done()
    spacing: 10
    readonly property bool on: Ryoku.Toggles.btOn
    readonly property var saved: Ryoku.BluetoothPower.devices
        .filter(d => Ryoku.BtLink.isSaved(d) || d.connected)
        .sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0))
    // BtLink names its signs in the shell's own set
    readonly property var signs: ({ gamepad: "sports_esports", phone: "smartphone" })

    WkSwitch { title: "Bluetooth"; on: root.on; onToggled: Ryoku.Toggles.toggleBt() }
    Column {
        visible: root.on
        width: parent.width
        spacing: 2
        Repeater {
            model: root.saved
            WkRow {
                required property var modelData
                readonly property string busy: Ryoku.BtLink.progress(modelData)
                readonly property string sign: Ryoku.BtLink.glyphFor(modelData)
                readonly property int charge: Ryoku.BtLink.batteryLevel(modelData)
                enabled: busy === ""
                lit: modelData.connected
                icon: root.signs[sign] || sign
                title: Ryoku.BtLink.label(modelData)
                note: busy || (modelData.connected ? "Conectado" : "Guardado")
                side: charge >= 0 ? charge + " %" : ""
                onClicked: {
                    if (modelData.connected)
                        Ryoku.BtLink.act(modelData, "disconnect");
                    else
                        Quickshell.execDetached(Ryoku.BtLink.linkCommand(modelData.address, null));
                }
            }
        }
    }
    WkText { visible: !root.on || root.saved.length === 0; quiet: true; text: root.on ? "No hay equipos guardados" : "El Bluetooth está apagado" }
    WkPress { text: "Emparejar otro"; onClicked: { root.done(); Bus.run("hub open bluetooth"); } }
}
