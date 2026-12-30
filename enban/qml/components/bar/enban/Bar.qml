import QtQuick
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic

// The strip along the top: workspaces and the song, the time, the notices and
// the network.
Rectangle {
    id: root
    property string screenName: ""
    property string section: ""
    signal asked(string key)
    // where the windows of the day, the notices and the network come out of
    readonly property rect dayRect: Qt.rect(dayKey.x, dayKey.y, dayKey.width, dayKey.height)
    readonly property rect noticesRect: Qt.rect(right.x + bellKey.x, right.y + bellKey.y, bellKey.width, bellKey.height)
    readonly property rect netRect: Qt.rect(right.x + netKey.x, right.y + netKey.y, netKey.width, netKey.height)
    height: 40
    color: "transparent"
    // a veil that goes out before the lower edge, so the strip draws no line across
    // the wallpaper; past half it starts to close below, and at the end it is solid
    readonly property real veil: Prefs.s.barOpacity / 100
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.alpha(EnInk.ground, root.veil) }
        GradientStop { position: 1; color: Qt.alpha(EnInk.ground, Math.max(0, root.veil * 2 - 1)) }
    }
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
        // on their own ground, to be read over any wallpaper
        Rectangle {
            width: spaces.width
            height: 30
            radius: 15
            color: EnInk.card
            Spaces { id: spaces; screenName: root.screenName }
        }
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
            id: bellKey
            objectName: "seña-avisos"
            // the ones that came since the last look
            readonly property int fresh: Array.from(Ryoku.Notifs.inbox || Ryoku.Notifs.history || []).filter(n => (Number((Ryoku.Notifs.arrivalMs || {})[n.id]) || 0) > Ryoku.Notifs.seenMs).length
            readonly property bool dnd: Ryoku.Toggles.dnd === true
            on: root.section === "notices"
            onPressed: root.asked("notices")
            Glyph { anchors.verticalCenter: parent.verticalCenter; name: bellKey.dnd ? "notifications_off" : "notifications"; size: 17; filled: bellKey.fresh > 0; ink: bellKey.dnd ? EnInk.fg3 : bellKey.fresh > 0 ? EnInk.sel : EnInk.fg2 }
            EnText { objectName: "pendientes"; anchors.verticalCenter: parent.verticalCenter; visible: bellKey.fresh > 0; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: bellKey.fresh > 99 ? "99+" : bellKey.fresh }
        }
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
