import QtQuick
import Quickshell
import Quickshell.Widgets

// The strip along the top: workspaces and the song, the time, and the signs of the
// sections.
Rectangle {
    id: root
    property string screenName: ""
    property string section: ""
    // the sign the open one came out of, if it is not its own
    property string via: ""
    property bool hidden: false
    signal asked(string key, string via)
    // where the windows come out of
    readonly property var places: Object.assign({ day: Qt.rect(dayKey.x, dayKey.y, dayKey.width, dayKey.height) }, signs.places)
    // what there is at each side of the time
    readonly property real side: dayKey.x - 12 - 8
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
            Spaces { id: spaces; screenName: root.screenName; room: root.side - song.width - 8 }
        }
        Key {
            id: song
            objectName: "seña-música"
            on: root.section === "music" && root.via === ""
            onPressed: root.asked("music", "music")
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
        on: root.section === "day" && root.via === ""
        onPressed: root.asked("day", "day")
        EnText {
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: 15
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            text: Qt.formatDateTime(clock.date, Prefs.s.clock24 ? "HH:mm" : "h:mm AP")
        }
    }
    Signs {
        id: signs
        x: parent.width - width - 8
        y: 5
        room: root.side
        hidden: root.hidden
        section: root.section
        via: root.via
        onAsked: (key, via) => root.asked(key, via)
    }
}
