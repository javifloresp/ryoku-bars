import QtQuick
import shell.services as Ryoku

// Right-hand status: processor, temperature, network and volume. Click opens
// quick settings; the wheel over it changes the volume.
Item {
    id: root
    signal activated()
    property bool hot: false

    readonly property var sinkAudio: Ryoku.Audio.sink && Ryoku.Audio.sink.audio
        ? Ryoku.Audio.sink.audio : null
    readonly property real vol: sinkAudio ? Number(sinkAudio.volume) || 0 : 0
    readonly property bool muted: sinkAudio ? sinkAudio.muted === true : false

    implicitWidth: row.implicitWidth + 16
    implicitHeight: Math.max(20, Prefs.s.islandHeight - 8)


    StateLayer {
        anchors.fill: parent
        hovered: h.hovered || root.hot
        pressed: t.pressed
    }

    component Chip: Row {
        property string icon: ""
        property string label: ""
        spacing: 4
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.icon
            size: 15
            color: Ryoku.Theme.onSurfaceVariant
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: parent.label.length > 0
            text: parent.label
            color: Ryoku.Theme.onSurface
            font.family: Ryoku.Theme.fontPrimary
            font.pixelSize: 12
            font.features: { "tnum": 1 }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 12
        Chip {
            icon: Ryoku.Network.kind === "ethernet" ? "lan"
                : Ryoku.Network.kind !== "wifi" ? "wifi_off"
                : Ryoku.Network.level > 0.66 ? "wifi"
                : Ryoku.Network.level > 0.33 ? "wifi_2_bar" : "wifi_1_bar"
        }
        Chip {
            icon: root.muted ? "volume_off" : root.vol > 0.5 ? "volume_up" : root.vol > 0 ? "volume_down" : "volume_mute"
            label: Math.round(root.vol * 100) + "%"
        }
    }

    HoverHandler { id: h; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: t; onTapped: root.activated() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (!root.sinkAudio)
                return;
            const now = Number(root.sinkAudio.volume) || 0;
            const steps = event.angleDelta.y > 0 ? 1 : -1;
            root.sinkAudio.volume = Math.max(0, Math.min(Math.max(1, now),
                now + steps * Ryoku.Audio.volumeStep / 100));
        }
    }
}
