import QtQuick
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The strip along the top: workspaces and the song, the time, and the network.
Rectangle {
    id: root
    property string screenName: ""
    property string section: ""
    signal asked(string key)
    // where the windows of the day and the network come out of
    readonly property rect dayRect: Qt.rect(dayKey.x, dayKey.y, dayKey.width, dayKey.height)
    readonly property rect netRect: Qt.rect(right.x + netKey.x, right.y + netKey.y, netKey.width, netKey.height)
    height: 40
    color: EnInk.ground
    Component.onCompleted: Tune.watch(root, true)
    Component.onDestruction: Tune.watch(root, false)

    component Key: Rectangle {
        id: key
        default property alias content: inside.data
        property bool on: false
        signal pressed()
        width: inside.implicitWidth + 20
        height: 30
        radius: 11
        color: on ? EnInk.lift : hover.hovered ? EnInk.field : EnInk.card
        Behavior on color { ColorAnimation { duration: Prefs.ms(160) } }
        Row { id: inside; anchors.centerIn: parent; spacing: 8 }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: key.pressed() }
    }

    Row {
        x: 8
        y: 5
        spacing: 8
        Spaces { screenName: root.screenName }
        Key {
            objectName: "seña-música"
            on: root.section === "music"
            onPressed: root.asked("music")
            ClippingRectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 11
                color: EnInk.lift
                Image { anchors.fill: parent; source: Tune.cover; sourceSize: Qt.size(44, 44); fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            EnText { anchors.verticalCenter: parent.verticalCenter; width: Math.min(190, implicitWidth); font.weight: Font.DemiBold; text: Tune.title }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Repeater {
                    model: 14
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: 3 + 15 * Tune.heat[16 + index * 2]
                        radius: 1.5
                        color: Tune.accent
                    }
                }
            }
        }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Key {
        id: dayKey
        objectName: "seña-día"
        x: Math.round((parent.width - width) / 2)
        y: 5
        on: root.section === "day"
        onPressed: root.asked("day")
        EnText {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 15
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            text: Qt.formatDateTime(clock.date, Prefs.s.clock24 ? "HH:mm" : "h:mm AP")
        }
    }
    Row {
        id: right
        x: parent.width - width - 8
        y: 5
        spacing: 8
        Key {
            id: netKey
            objectName: "seña-red"
            on: root.section === "net"
            onPressed: root.asked("net")
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: Ryoku.Network.kind === "ethernet" ? "lan" : Ryoku.Network.activeSsid ? "wifi" : "wifi_off"; size: 17; filled: true; ink: EnInk.sel }
            EnText { anchors.verticalCenter: parent.verticalCenter; width: Math.min(140, implicitWidth); text: Ryoku.Network.kind === "ethernet" ? "Cable" : Ryoku.Network.activeSsid || "Sin conexión" }
        }
    }
}
