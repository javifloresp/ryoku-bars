import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The time, the weather now, in the next hours and days, and the month.
Item {
    id: root
    // it shows, and it shows and nothing moves
    property bool live: false
    property bool calm: false
    readonly property var hints: [["← →", "Mes"], ["Inicio", "Hoy"]]
    implicitWidth: 860
    implicitHeight: 440
    function key(event) {
        if (event.key === Qt.Key_Left)
            root.shift -= 1;
        else if (event.key === Qt.Key_Right)
            root.shift += 1;
        else if (event.key === Qt.Key_Home)
            root.shift = 0;
        else
            return false;
        return true;
    }
    property int shift: 0
    onLiveChanged: {
        if (live)
            shift = 0;
        Ryoku.Session.watchers = Math.max(0, Ryoku.Session.watchers + (live ? 1 : -1));
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")
    readonly property date today: clock.date
    readonly property int hour: today.getHours()
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    readonly property int lead: (month.getDay() + 6) % 7 // weeks start on Monday
    readonly property var sky: Sky.now
    readonly property int minute: hour * 60 + today.getMinutes()
    readonly property bool sunny: minute >= Sky.minutes(sky.sunrise) && minute < Sky.minutes(sky.sunset)
    readonly property real uv: Number(sky.uvIndex !== undefined ? sky.uvIndex : sky.uv)
    readonly property var hours: Array.from(Ryoku.Weather.hourly || []).slice(0, 8)
    readonly property var temps: hours.map(h => Number(h.temp !== undefined ? h.temp : parseFloat(h.temperature)) || 0)
    readonly property var days: Array.from(Ryoku.Weather.daily || []).slice(0, 6)
    function title(s) { return s.charAt(0).toUpperCase() + s.slice(1); }

    AwCard {
        width: 440
        height: 150
        AwText { id: now; x: 20; y: 8; font.pixelSize: 72; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: String(Prefs.s.clock24 ? root.hour : root.hour % 12 || 12) + ":" + String(root.today.getMinutes()).padStart(2, "0") }
        AwText { visible: !Prefs.s.clock24; anchors.left: now.right; anchors.leftMargin: 6; anchors.baseline: now.baseline; font.pixelSize: 16; font.weight: Font.DemiBold; quiet: true; text: root.hour < 12 ? "AM" : "PM" }
        Column {
            anchors.right: parent.right
            anchors.rightMargin: 20
            y: 26
            AwText { anchors.right: parent.right; font.pixelSize: 18; font.weight: Font.DemiBold; color: AwInk.sel; text: root.title(root.es.dayName(root.today.getDay(), Locale.LongFormat)) }
            AwText { anchors.right: parent.right; font.pixelSize: 14; color: AwInk.fg2; text: root.today.getDate() + " de " + root.es.monthName(root.today.getMonth(), Locale.LongFormat) }
        }
        Row {
            x: 16
            y: 108
            spacing: 6
            AwFact { icon: "schedule"; says: "Encendida " + Ryoku.Session.uptimeText }
            AwFact { icon: root.sunny ? "wb_twilight" : "wb_sunny"; says: !Ryoku.Weather.available || !root.sky.sunrise ? "" : root.sunny ? "Se mete " + Sky.time(root.sky.sunset) : "Sale " + Sky.time(root.sky.sunrise) }
            AwFact { icon: "bedtime"; says: Ryoku.Weather.available && Ryoku.Weather.moon ? "Luna " + Ryoku.Weather.moon.illumination + "%" : "" }
        }
    }

    AwCard {
        y: 162
        width: 440
        height: 278
        clip: true
        AwText { visible: !Ryoku.Weather.available; anchors.centerIn: parent; quiet: true; text: "Todavía no hay datos del clima" }
        Item {
            anchors.fill: parent
            visible: Ryoku.Weather.available
            Glyph { x: 18; y: 16; name: WeatherGlyph.name(root.sky.icon || ""); size: 48; filled: true; ink: AwInk.sel }
            AwText { id: degrees; x: 80; y: 8; font.pixelSize: 44; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: String(Ryoku.Weather.temp).replace(/[CF]$/, "") }
            Column {
                anchors.left: degrees.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 16
                y: 17
                AwText { width: parent.width; font.pixelSize: 15; font.weight: Font.DemiBold; text: Sky.says }
                AwText { width: parent.width; font.pixelSize: 12; quiet: true; text: Ryoku.Weather.city + " · se siente " + Ryoku.Weather.feels + "°" }
            }
            Row {
                x: 16
                y: 70
                spacing: 6
                AwFact { icon: "rainy"; says: "Lluvia " + (parseFloat(root.sky.precipProb) || 0) + "%" }
                AwFact { icon: "humidity_percentage"; says: Ryoku.Weather.humidity + "%" }
                AwFact { icon: "air"; says: Math.round(Ryoku.Weather.wind) + " " + String(root.sky.windUnits || "km/h").replace("winds", "").trim() }
                AwFact { icon: "sunny"; alarm: root.uv >= 8; says: isFinite(root.uv) ? "UV " + Math.round(root.uv) : "" }
            }
            // the next hours
            AwGraph {
                y: 122
                width: parent.width
                height: 50
                calm: root.calm
                values: root.temps
                least: Math.min(...root.temps) - 4
                most: Math.max(...root.temps) + 1
            }
            Repeater {
                model: root.hours.length
                Column {
                    required property int index
                    readonly property real slot: 440 / Math.max(1, root.hours.length)
                    x: index * slot
                    y: 104
                    width: slot
                    AwText { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: Math.round(root.temps[parent.index]) + "°" }
                    Item { width: 1; height: 38 }
                    AwTag { width: parent.width; horizontalAlignment: Text.AlignHCenter; color: AwInk.fg2; text: parent.index === 0 ? "Ahora" : Sky.hour(root.hours[parent.index].time || root.hours[parent.index].hour) }
                }
            }
            Row {
                x: 12
                y: 184
                Repeater {
                    model: root.days
                    Column {
                        id: ahead
                        required property var modelData
                        required property int index
                        width: 416 / Math.max(1, root.days.length)
                        spacing: 5
                        AwText { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; color: ahead.index === 0 ? AwInk.sel : AwInk.fg2; text: ahead.index === 0 ? "Hoy" : root.title(root.es.dayName((root.today.getDay() + ahead.index) % 7, Locale.ShortFormat).replace(".", "")) }
                        Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: WeatherGlyph.name(ahead.modelData.icon); size: 24; filled: true; ink: ahead.index === 0 ? AwInk.sel : AwInk.fg2 }
                        AwText { width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; text: Math.round(ahead.modelData.hi) + "°" }
                        AwTag { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Math.round(ahead.modelData.lo) + "°" }
                    }
                }
            }
        }
    }

    AwCard {
        x: 452
        width: 408
        height: 440
        AwText { x: 22; y: 18; font.pixelSize: 20; font.weight: Font.Bold; text: root.title(root.es.monthName(root.month.getMonth(), Locale.LongFormat)) + " " + root.month.getFullYear() }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 14
            spacing: 4
            AwPress { visible: root.shift !== 0; height: 32; text: "Hoy"; onClicked: root.shift = 0 }
            AwRound { width: 34; height: 32; icon: "chevron_left"; onClicked: root.shift -= 1 }
            AwRound { width: 34; height: 32; icon: "chevron_right"; onClicked: root.shift += 1 }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => root.shift += event.angleDelta.y > 0 ? -1 : 1
        }
        Grid {
            x: 12
            y: 62
            columns: 7
            Repeater {
                model: ["Lu", "Ma", "Mi", "Ju", "Vi", "Sá", "Do"]
                AwText { required property string modelData; width: 384 / 7; height: 28; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.pixelSize: 12; font.weight: Font.DemiBold; quiet: true; text: modelData }
            }
            // always six weeks, with the days of the months beside it
            Repeater {
                model: 42
                Item {
                    id: day
                    required property int index
                    readonly property date date: new Date(root.month.getFullYear(), root.month.getMonth(), index - root.lead + 1)
                    readonly property bool own: date.getMonth() === root.month.getMonth()
                    readonly property bool now: date.toDateString() === root.today.toDateString()
                    width: 384 / 7
                    height: 56
                    Rectangle { visible: day.now; anchors.centerIn: parent; width: 42; height: 42; radius: 21; color: AwInk.sel }
                    AwText { anchors.centerIn: parent; font.pixelSize: 16; font.weight: day.now ? Font.Bold : Font.Medium; font.features: { "tnum": 1 }; text: String(day.date.getDate()); opacity: day.own || day.now ? 1 : 0.4; color: day.now ? AwInk.inkOnSel : !day.own || day.index % 7 > 4 ? AwInk.fg3 : AwInk.fg }
                }
            }
        }
    }
}
