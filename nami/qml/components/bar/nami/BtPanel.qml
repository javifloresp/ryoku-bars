import QtQuick
import Quickshell
import shell.services as Ryoku

// Bluetooth: the radio switch and the saved devices; click one to connect or
// disconnect it. Pairing new devices stays in Ryoku Settings.
Item {
    id: root
    signal done()
    implicitWidth: 380
    implicitHeight: col.implicitHeight

    readonly property var saved: Ryoku.BluetoothPower.devices
        .filter(d => Ryoku.BtLink.isSaved(d) || d.connected)
        .sort((a, b) => (b.connected ? 1 : 0) - (a.connected ? 1 : 0))

    function act(d) {
        if (d.connected)
            Ryoku.BtLink.act(d, "disconnect");
        else
            Quickshell.execDetached(Ryoku.BtLink.linkCommand(d.address, null));
    }

    Column {
        id: col
        width: parent.width
        spacing: 10

        Row {
            width: parent.width
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - sw.width
                text: "Bluetooth"
                color: Ryoku.Theme.onSurface
                font.family: Ryoku.Theme.fontPrimary
                font.pixelSize: 16
                font.weight: Font.DemiBold
            }
            // the radio switch
            Rectangle {
                id: sw
                width: 48
                height: 28
                radius: 14
                color: Ryoku.Toggles.btOn ? Ryoku.Theme.primary : Prefs.card
                Behavior on color { ColorAnimation { duration: Motion.effectsMs } }
                Rectangle {
                    width: 20
                    height: 20
                    radius: 10
                    y: 4
                    x: Ryoku.Toggles.btOn ? parent.width - width - 4 : 4
                    color: Ryoku.Toggles.btOn ? Ryoku.Theme.onPrimary : Ryoku.Theme.outline
                    Behavior on x { NumberAnimation { duration: Motion.spatialFastMs; easing.type: Easing.BezierSpline; easing.bezierCurve: Motion.spatialFast } }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Ryoku.Toggles.toggleBt() }
            }
        }

        Text {
            visible: !Ryoku.Toggles.btOn || root.saved.length === 0
            width: parent.width
            height: 56
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: !Ryoku.Toggles.btOn ? "Bluetooth apagado" : "No hay equipos guardados"
            color: Ryoku.Theme.onSurfaceVariant
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 13
        }

        Repeater {
            model: Ryoku.Toggles.btOn ? root.saved : []
            Rectangle {
                id: dev
                required property var modelData
                readonly property string busy: Ryoku.BtLink.progress(modelData)
                readonly property int battery: Ryoku.BtLink.batteryLevel(modelData)
                width: col.width
                height: 52
                radius: 16
                color: modelData.connected ? Qt.alpha(Ryoku.Theme.primary, 0.16) : Prefs.card

                StateLayer { anchors.fill: parent; radius: parent.radius; hovered: dh.hovered; pressed: dt.pressed }
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Ryoku.BtLink.glyphFor(dev.modelData)
                        size: 20
                        filled: dev.modelData.connected
                        color: dev.modelData.connected ? Ryoku.Theme.primary : Ryoku.Theme.onSurfaceVariant
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32 - batt.width - 12
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: Ryoku.BtLink.label(dev.modelData)
                            color: Ryoku.Theme.onSurface
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: dev.busy || (dev.modelData.connected ? "Conectado" : "Toca para conectar")
                            color: Ryoku.Theme.onSurfaceVariant
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 11
                        }
                    }
                    Row {
                        id: batt
                        anchors.verticalCenter: parent.verticalCenter
                        visible: dev.battery >= 0
                        spacing: 3
                        Glyph { anchors.verticalCenter: parent.verticalCenter; text: "battery_full"; size: 14; color: Ryoku.Theme.onSurfaceVariant }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: dev.battery + "%"
                            color: Ryoku.Theme.onSurfaceVariant
                            font.family: Ryoku.Theme.fontPrimary
                            font.pixelSize: 11
                        }
                    }
                }
                HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: dt; enabled: dev.busy === ""; onTapped: root.act(dev.modelData) }
            }
        }

        Item {
            width: parent.width
            height: 32
            Rectangle {
                anchors.right: parent.right
                width: more.implicitWidth + 24
                height: 32
                radius: 16
                color: Prefs.card
                StateLayer { anchors.fill: parent; hovered: mh.hovered; pressed: mt.pressed }
                Text {
                    id: more
                    anchors.centerIn: parent
                    text: "Emparejar o más opciones"
                    color: Ryoku.Theme.onSurface
                    font.family: Ryoku.Theme.fontPrimary
                    font.pixelSize: 12
                }
                HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor }
                TapHandler { id: mt; onTapped: { root.done(); Ryoku.ShellState.requestSurface("settings", ""); } }
            }
        }
    }
}
