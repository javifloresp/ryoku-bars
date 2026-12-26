import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The month, with the wheel or the arrows to move through it, then the weather
// now and in the next days.
Column {
    id: root
    spacing: 12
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

    TsHead { title: root.title(root.es.monthName(root.month.getMonth(), Locale.LongFormat)); note: String(root.month.getFullYear()) }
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
            model: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]
            TsTag { required property string modelData; width: grid.cell; height: 22; horizontalAlignment: Text.AlignHCenter; text: modelData }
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
                height: 29
                Rectangle { visible: day.now; anchors.centerIn: parent; width: 28; height: 28; radius: 14; color: TsInk.sel }
                TsText { anchors.centerIn: parent; visible: day.number > 0 && day.number <= root.length; quiet: !day.now && day.index % 7 > 4; text: String(day.number); color: day.now ? TsInk.inkOnSel : quiet ? TsInk.fg3 : TsInk.fg }
            }
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        TsPress { text: "Anterior"; onClicked: root.shift -= 1 }
        TsPress { text: "Siguiente"; onClicked: root.shift += 1 }
        TsPress { visible: root.shift !== 0; text: "Volver a hoy"; onClicked: root.shift = 0 }
    }
    TsHead { title: "Clima"; note: Ryoku.Weather.available ? Ryoku.Weather.city : "" }
    TsText { visible: !Ryoku.Weather.available; quiet: true; text: "Todavía no hay datos del clima" }
    Row {
        visible: Ryoku.Weather.available
        spacing: 14
        TsText { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 28; text: Ryoku.Weather.temp }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            TsText { text: Ryoku.Weather.conditionText }
            TsText { quiet: true; font.pixelSize: 11; text: "Sensación " + Ryoku.Weather.feels + "° · humedad " + Ryoku.Weather.humidity + " %" }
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
                height: 27
                TsText { anchors.verticalCenter: parent.verticalCenter; quiet: ahead.index > 0; font.pixelSize: 13; text: root.shortDay(ahead.index) }
                Glyph { x: 54; anchors.verticalCenter: parent.verticalCenter; name: WeatherGlyph.name(ahead.modelData.icon); size: 17; ink: TsInk.fg3 }
                TsText { x: 84; width: 32; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; quiet: true; font.pixelSize: 12; text: Math.round(ahead.modelData.lo) + "°" }
                Item {
                    id: track
                    x: 130
                    width: parent.width - x - 44
                    height: 5
                    anchors.verticalCenter: parent.verticalCenter
                    Rectangle { width: parent.width; height: 5; radius: 2.5; color: TsInk.lift }
                    Rectangle {
                        x: track.width * (Number(ahead.modelData.lo) - root.low) / ahead.span
                        width: Math.max(3, track.width * (Number(ahead.modelData.hi) - Number(ahead.modelData.lo)) / ahead.span)
                        height: 5
                        radius: 2.5
                        color: ahead.index === 0 ? TsInk.sel : TsInk.fg3
                    }
                }
                TsText { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12; text: Math.round(ahead.modelData.hi) + "°" }
            }
        }
    }
}
