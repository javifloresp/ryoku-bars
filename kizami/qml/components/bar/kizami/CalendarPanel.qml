import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The month, with the arrows or the wheel to move through it, then the weather
// now, in the next hours and in the next days.
Column {
    id: root
    spacing: 13

    property int shift: 0
    onVisibleChanged: if (visible) shift = 0

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")
    readonly property date today: clock.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7 // weeks start on Monday
    readonly property int length: new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()

    readonly property var days: Ryoku.Weather.daily.slice(0, 5)
    readonly property real low: Math.min(...days.map(d => Number(d.lo)))
    readonly property real high: Math.max(...days.map(d => Number(d.hi)))

    function title(s) { return s.charAt(0).toUpperCase() + s.slice(1); }
    function shortDay(offset) {
        const d = new Date(root.today.getFullYear(), root.today.getMonth(), root.today.getDate() + offset);
        return offset === 0 ? "Hoy" : root.title(root.es.dayName(d.getDay(), Locale.ShortFormat).replace(".", ""));
    }

    Heading { title: root.title(root.es.monthName(root.month.getMonth(), Locale.LongFormat)); mark: String(root.month.getFullYear()) }
    Grid {
        id: grid
        width: parent.width
        columns: 7
        readonly property real cell: width / 7
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.shift += event.angleDelta.y > 0 ? -1 : 1
        }
        Repeater {
            model: ["L", "M", "X", "J", "V", "S", "D"]
            Tag {
                required property string modelData
                width: grid.cell
                height: 20
                horizontalAlignment: Text.AlignHCenter
                text: modelData
            }
        }
        // always six weeks, so the window keeps its height from month to month
        Repeater {
            model: 42
            Item {
                id: day
                required property int index
                readonly property int number: index - root.lead + 1
                readonly property bool now: root.shift === 0 && number === root.today.getDate()
                width: grid.cell
                height: 32
                CutRect { visible: day.now; anchors.centerIn: parent; width: 32; height: 28; cut: 5; fill: Lithic.gold }
                Label {
                    anchors.centerIn: parent
                    visible: day.number > 0 && day.number <= root.length
                    typeRole: "body"
                    numeric: true
                    font.weight: day.now ? Font.Bold : Font.Normal
                    ink: day.now ? Lithic.onGold : day.index % 7 > 4 ? Lithic.fg3 : Lithic.fg
                    text: String(day.number)
                }
            }
        }
    }
    Row {
        spacing: 8
        IconPlaque { small: true; kind: "quiet"; glyph: "chevron_left"; accessibleName: "Mes anterior"; onClicked: root.shift -= 1 }
        IconPlaque { small: true; kind: "quiet"; glyph: "chevron_right"; accessibleName: "Mes siguiente"; onClicked: root.shift += 1 }
        Plaque { visible: root.shift !== 0; small: true; kind: "quiet"; text: "Volver a hoy"; onClicked: root.shift = 0 }
    }

    Heading { title: "Clima"; mark: Ryoku.Weather.available ? Ryoku.Weather.city : "" }
    Label { visible: !Ryoku.Weather.available; typeRole: "body"; inkRole: "fg2"; text: "Todavía no hay datos del clima" }
    Row {
        visible: Ryoku.Weather.available
        spacing: 13
        Glyph { anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(Ryoku.Weather.current ? Ryoku.Weather.current.icon : ""); size: 36; ink: Lithic.goldInk }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Ryoku.Weather.temp
            color: Lithic.fg
            font.family: Lithic.font.sans
            font.pixelSize: 28
            font.weight: Font.Bold
            renderType: Text.NativeRendering
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Label { typeRole: "body"; text: Ryoku.Weather.conditionText }
            Label { typeRole: "monoSm"; inkRole: "fg3"; text: "sensación " + Ryoku.Weather.feels + "° · humedad " + Ryoku.Weather.humidity + " %" }
        }
    }
    Row {
        id: hours
        readonly property var next: Ryoku.Weather.hourly.slice(0, 6)
        visible: Ryoku.Weather.available && next.length > 0
        width: parent.width
        Repeater {
            model: hours.next
            Column {
                id: hour
                required property var modelData
                width: hours.width / hours.next.length
                spacing: 5
                Tag { anchors.horizontalCenter: parent.horizontalCenter; text: String(hour.modelData.time || "") }
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: WeatherGlyph.name(hour.modelData.icon); size: 18; ink: Lithic.fg2 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; typeRole: "body"; numeric: true; text: hour.modelData.temp + "°" }
            }
        }
    }
    Column {
        visible: Ryoku.Weather.available && root.days.length > 0
        width: parent.width
        Repeater {
            model: root.days
            Item {
                id: ahead
                required property var modelData
                required property int index
                readonly property real span: Math.max(1, root.high - root.low)
                width: root.width
                height: 28
                Rectangle { width: parent.width; height: 1; color: Lithic.vein }
                Label { anchors.verticalCenter: parent.verticalCenter; typeRole: "body"; inkRole: "fg2"; text: root.shortDay(ahead.index) }
                Glyph { x: 56; anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(ahead.modelData.icon); size: 18; ink: Lithic.fg2 }
                Label { x: 92; width: 32; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; typeRole: "monoSm"; inkRole: "fg3"; numeric: true; text: Math.round(ahead.modelData.lo) + "°" }
                Rectangle {
                    id: track
                    x: 137
                    width: parent.width - x - 45
                    height: 3
                    anchors.verticalCenter: parent.verticalCenter
                    color: Lithic.field
                    Rectangle {
                        x: track.width * (Number(ahead.modelData.lo) - root.low) / ahead.span
                        width: Math.max(3, track.width * (Number(ahead.modelData.hi) - Number(ahead.modelData.lo)) / ahead.span)
                        height: 3
                        color: ahead.index === 0 ? Lithic.gold : Lithic.fg2
                    }
                }
                Label { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; typeRole: "monoSm"; numeric: true; text: Math.round(ahead.modelData.hi) + "°" }
            }
        }
    }
}
