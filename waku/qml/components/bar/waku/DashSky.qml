import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets
import shell.services as Ryoku
import Lithic
import "WeatherGlyph.js" as WeatherGlyph

// The weather: now, hour by hour, the sun and the moon, and the week.
Item {
    id: root
    property bool live: false
    width: 800
    height: 470
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property var es: Qt.locale("es")
    readonly property var now: Sky.now
    readonly property var today: Ryoku.Weather.daily[0] || ({})
    readonly property var days: Ryoku.Weather.daily.slice(0, 7)
    readonly property real low: Math.min(...days.map(d => Number(d.lo)))
    readonly property real high: Math.max(...days.map(d => Number(d.hi)))
    readonly property var hours: Ryoku.Weather.hourly.slice(0, 12)
    readonly property var temps: hours.map(h => parseFloat(h.temp) || 0)
    readonly property real cold: Math.min(...temps)
    readonly property real warm: Math.max(...temps)
    // the curves are drawn once the page has stopped
    property bool calm: false
    onVisibleChanged: if (!visible) calm = false
    Timer { interval: Prefs.ms(400) + 20; running: root.live && !root.calm; onTriggered: root.calm = true }

    WkText { visible: !Ryoku.Weather.available; anchors.centerIn: parent; quiet: true; text: "Todavía no hay datos del clima" }
    Item {
        anchors.fill: parent
        visible: Ryoku.Weather.available

        ClippingRectangle {
            width: 290; height: 226; radius: 16
            color: WkInk.tint
            // the sign again, large and faint, behind the figures
            Glyph { x: 138; y: -28; name: WeatherGlyph.name(root.now.icon || ""); size: 190; ink: Qt.alpha(WkInk.sel, 0.13) }
            Row { x: 18; y: 18; spacing: 6; Glyph { anchors.verticalCenter: parent.verticalCenter; name: "location_on"; size: 16; filled: true; ink: WkInk.sel } WkText { font.weight: Font.DemiBold; text: Ryoku.Weather.city } }
            WkText { x: 16; y: 56; font.pixelSize: 68; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: Ryoku.Weather.tempNow + "°" }
            WkText { x: 18; y: 144; width: 250; font.pixelSize: 17; font.weight: Font.DemiBold; color: WkInk.sel; text: Sky.says }
            WkText { x: 18; y: 172; color: WkInk.fg2; font.pixelSize: 12; text: "Se siente como " + Ryoku.Weather.feels + "°" }
            Row {
                x: 18; y: 194; spacing: 12
                Repeater {
                    model: [["arrow_upward", root.today.hi], ["arrow_downward", root.today.lo]]
                    Row { id: edge; required property var modelData; spacing: 2; Glyph { anchors.verticalCenter: parent.verticalCenter; name: edge.modelData[0]; size: 14; ink: WkInk.fg2 } WkText { font.pixelSize: 12; font.weight: Font.DemiBold; text: Math.round(edge.modelData[1]) + "°" } }
                }
            }
        }

        // hour by hour
        ClippingRectangle {
            id: ahead
            x: 300; width: 500; height: 226; radius: 16
            color: WkInk.card
            readonly property real step: width / Math.max(1, root.hours.length)
            function up(t) { return 0.12 + 0.76 * (t - root.cold) / Math.max(1, root.warm - root.cold); }
            WkText { x: 18; y: 14; font.weight: Font.DemiBold; text: "Las próximas horas" }
            // from the middle of the first hour to the middle of the last
            WkGraph { x: ahead.step / 2; y: 74; width: parent.width - ahead.step; height: 84; values: root.calm ? root.temps.map(ahead.up) : [] }
            Repeater {
                model: root.hours
                Item {
                    id: hour
                    required property var modelData
                    required property int index
                    x: index * ahead.step; width: ahead.step; height: parent.height
                    readonly property real point: 74 + 84 - 2 - ahead.up(root.temps[index]) * 80
                    WkText { width: parent.width; y: hour.point - 24; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; color: hour.index === 0 ? WkInk.sel : WkInk.fg; text: Math.round(root.temps[hour.index]) + "°" }
                    Rectangle { visible: root.calm; anchors.horizontalCenter: parent.horizontalCenter; y: hour.point - 3; width: hour.index === 0 ? 10 : 6; height: width; radius: width / 2; color: hour.index === 0 ? WkInk.fg : WkInk.sel }
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; y: 170; name: WeatherGlyph.name(hour.modelData.icon); size: 18; ink: WkInk.fg2 }
                    WkTag { width: parent.width; y: 196; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 10; color: hour.index === 0 ? WkInk.sel : WkInk.fg3; text: { const m = Sky.minutes(hour.modelData.time); return hour.index === 0 ? "Ahora" : m < 0 ? String(hour.modelData.time) : Prefs.s.clock24 ? Math.floor(m / 60) + " h" : (Math.floor(m / 60) % 12 || 12) + (m < 720 ? " am" : " pm"); } }
                }
            }
        }

        Row {
            y: 236
            spacing: 10
            Repeater {
                model: {
                    const uv = Number(root.now.uvIndex !== undefined ? root.now.uvIndex : root.now.uv);
                    return [
                        { icon: "rainy", name: "Lluvia", says: (parseFloat(root.now.precipProb) || 0) + " %", part: (parseFloat(root.now.precipProb) || 0) / 100 },
                        { icon: "humidity_percentage", name: "Humedad", says: Ryoku.Weather.humidity + " %", part: Ryoku.Weather.humidity / 100 },
                        { icon: "air", name: "Viento", says: Math.round(Ryoku.Weather.wind) + " " + (String(root.now.windUnits).includes("mph") ? "mph" : "km/h"), part: Ryoku.Weather.wind / 60 },
                        isFinite(uv) ? { icon: "sunny", name: "Rayos UV", says: Math.round(uv) + (uv < 3 ? " · bajo" : uv < 6 ? " · medio" : uv < 8 ? " · alto" : " · muy alto"), part: uv / 11, alarm: uv >= 8 }
                            : { icon: "compress", name: "Presión", says: String(root.now.pressure || "—"), part: 0.5 }];
                }
                WkCard {
                    id: fact
                    required property var modelData
                    width: 192.5; height: 78
                    Rectangle { x: 12; y: 12; width: 34; height: 34; radius: 11; color: WkInk.tint; Glyph { anchors.centerIn: parent; name: fact.modelData.icon; size: 19; filled: true; ink: WkInk.sel } }
                    WkTag { x: 56; y: 11; text: fact.modelData.name }
                    WkText { x: 56; y: 25; width: parent.width - 64; font.pixelSize: 15; font.weight: Font.Bold; font.features: { "tnum": 1 }; text: fact.modelData.says }
                    WkLine { x: 14; y: 60; width: parent.width - 28; part: fact.modelData.part; alarm: fact.modelData.alarm === true }
                }
            }
        }

        // the way of the sun
        WkCard {
            id: sun
            y: 324; width: 236; height: 146; radius: 16
            readonly property int rise: Sky.minutes(root.now.sunrise)
            readonly property int down: Sky.minutes(root.now.sunset)
            readonly property int at: clock.date.getHours() * 60 + clock.date.getMinutes()
            readonly property real part: up ? Math.max(0, Math.min(1, (at - rise) / (down - rise))) : 0
            readonly property bool up: at > rise && at < down
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: WkInk.lift; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 118; centerY: 92; radiusX: 84; radiusY: 70; startAngle: 180; sweepAngle: 180 } }
                ShapePath { strokeColor: sun.up ? WkInk.amber : "transparent"; strokeWidth: 3; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathAngleArc { centerX: 118; centerY: 92; radiusX: 84; radiusY: 70; startAngle: 180; sweepAngle: Math.max(0.1, 180 * sun.part) } }
            }
            Rectangle { visible: sun.up; width: 18; height: 18; radius: 9; color: WkInk.amber; border { width: 3; color: WkInk.card } x: 118 - 84 * Math.cos(Math.PI * sun.part) - 9; y: 92 - 70 * Math.sin(Math.PI * sun.part) - 9 }
            Column {
                y: 46; anchors.horizontalCenter: parent.horizontalCenter
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: sun.up ? "wb_sunny" : "bedtime"; size: 22; filled: true; ink: sun.up ? WkInk.amber : WkInk.sel }
                WkTag { anchors.horizontalCenter: parent.horizontalCenter; text: { const left = sun.up ? sun.down - sun.at : (sun.rise - sun.at + 1440) % 1440; return (sun.up ? "Oscurece en " : "Amanece en ") + (left >= 60 ? Math.floor(left / 60) + " h" : left + " min"); } }
            }
            WkText { x: 14; y: 104; font.pixelSize: 12; font.weight: Font.DemiBold; text: root.now.sunrise || "" }
            WkText { anchors.right: parent.right; anchors.rightMargin: 14; y: 104; font.pixelSize: 12; font.weight: Font.DemiBold; text: root.now.sunset || "" }
            WkTag { visible: Ryoku.Weather.moon !== null; y: 124; anchors.horizontalCenter: parent.horizontalCenter; text: Ryoku.Weather.moon ? "Luna al " + Ryoku.Weather.moon.illumination + " %" : "" }
        }

        // the week, each day against the coldest and the warmest of them
        WkCard {
            id: week
            x: 246; y: 324; width: 554; height: 146; radius: 16
            readonly property real step: (width - 16) / Math.max(1, root.days.length)
            Repeater {
                model: root.days
                Item {
                    id: day
                    required property var modelData
                    required property int index
                    readonly property real span: Math.max(1, root.high - root.low)
                    x: 8 + index * week.step; width: week.step; height: parent.height
                    Rectangle { visible: day.index === 0; anchors.fill: parent; anchors.margins: 6; radius: 12; color: WkInk.tint }
                    WkText { y: 14; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; font.capitalization: Font.Capitalize; color: day.index === 0 ? WkInk.sel : WkInk.fg; text: day.index === 0 ? "Hoy" : root.es.dayName((clock.date.getDay() + day.index) % 7, Locale.ShortFormat).replace(".", "") }
                    Glyph { y: 33; anchors.horizontalCenter: parent.horizontalCenter; name: WeatherGlyph.name(day.modelData.icon); size: 21; ink: WkInk.fg2 }
                    WkText { y: 58; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 12; font.weight: Font.DemiBold; text: Math.round(day.modelData.hi) + "°" }
                    Rectangle {
                        y: 76; anchors.horizontalCenter: parent.horizontalCenter; width: 5; height: 38; radius: 2.5; color: WkInk.lift
                        Rectangle {
                            width: 5; radius: 2.5; color: WkInk.sel
                            y: 38 * (root.high - Number(day.modelData.hi)) / day.span
                            height: Math.max(5, 38 * (Number(day.modelData.hi) - Number(day.modelData.lo)) / day.span)
                        }
                    }
                    WkTag { y: 117; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Math.round(day.modelData.lo) + "°" }
                }
            }
        }
    }
}
