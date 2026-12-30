import QtQuick
import Quickshell
import shell.services as Ryoku
import Lithic

// The time in the middle and the next twelve hours in orbit, each where the hand
// of a clock would point to it. Beside it, the month. Without the weather the
// hours stay, as the numbers of the clock.
Item {
    id: root
    property bool live: false
    implicitWidth: 672
    implicitHeight: 382
    readonly property var pieces: [title, letters, month, foot]
    readonly property var springs: [core.spring].concat(Array.from({ length: orbit.count }, (_, i) => orbit.itemAt(i)).filter(h => h).sort((a, b) => a.rank - b.rank).map(h => h.spring), pieces.map(p => p.spring))
    // moved by the stage too, but not part of coming and going
    readonly property var loose: [roll]
    signal stirred()

    readonly property var es: Qt.locale("es")
    property date today: clock.date
    readonly property int hour: today.getHours()
    readonly property point hub: Qt.point(190, 191)
    readonly property real far: 138
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function big(s) { return s.charAt(0).toUpperCase() + s.slice(1); }
    function two(n) { return String(n).padStart(2, "0"); }

    // the weather
    readonly property var hours: Ryoku.Weather.available === true ? Array.from(Ryoku.Weather.hourly || []) : []
    readonly property var days: Array.from(Ryoku.Weather.daily || [])
    // What it sends may be old, and the time it says it was sent has no date. The
    // days do have a name: today's says how many went by since the first, and with
    // the first hour, where now is among the hours. -1 when it cannot be told.
    readonly property int gone: days.findIndex(d => String(d.weekday).slice(0, 3) === ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][today.getDay()])
    readonly property int since: {
        const at = gone < 0 || hours.length === 0 ? NaN : gone * 24 + hour - hourOf(hours[0]);
        return at >= 0 ? at : -1;
    }
    // all twelve hours or none
    readonly property bool sky: since >= 0 && since + 12 <= hours.length
    // the reading of now, or what was expected for this hour if it is an old one
    readonly property var now: !sky ? null : since === 0 && Ryoku.Weather.current || hours[since]
    readonly property var first: sky ? days[gone] : null
    // it sends "17", and "05 PM" or "17:00" to be read
    function hourOf(h) {
        if (h.hour !== undefined)
            return Number(h.hour);
        const n = parseInt(h.time);
        return /[ap]/i.test(h.time) ? n % 12 + (/p/i.test(h.time) ? 12 : 0) : n;
    }
    function sign(icon) {
        return {
            "clear-day": "sunny", "clear-night": "clear_night", "partly-cloudy-day": "partly_cloudy_day", "partly-cloudy-night": "partly_cloudy_night",
            "cloudy": "cloud", "overcast": "cloud", "fog": "foggy", "mist": "foggy", "drizzle": "rainy_light", "rain-light": "rainy_light",
            "rain": "rainy", "rain-heavy": "rainy_heavy", "sleet": "weather_mix", "hail": "weather_hail", "snow-light": "weather_snowy",
            "snow": "weather_snowy", "snow-heavy": "snowing_heavy", "thunderstorm": "thunderstorm", "windy": "air"
        }[String(icon || "").replace(/^wx-/, "")] || "thermostat";
    }
    function mood(icon) {
        const k = String(icon || "");
        const found = [[/thunder/, "tormenta"], [/hail/, "granizo"], [/snow|sleet/, "nieve"], [/rain|drizzle/, "lluvia"], [/fog|mist/, "niebla"], [/partly/, "medio nublado"], [/cloudy|overcast/, "nublado"], [/clear/, "despejado"], [/windy/, "viento"]].find(m => m[0].test(k));
        return found ? found[1] : "";
    }
    // a temperature, or nothing if it did not come
    function warm(t) { return typeof t === "number" && isFinite(t) ? Math.round(t) + "°" : ""; }

    // the month: how many from this one
    property int shift: 0
    property int weekStart: Qt.locale().firstDayOfWeek
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + shift, 1)
    // when the month changes, another one being looked at stays in sight
    readonly property int monthNow: today.getFullYear() * 12 + today.getMonth()
    property int monthWas: 0
    Component.onCompleted: monthWas = monthNow
    onMonthNowChanged: {
        const by = monthNow - monthWas;
        monthWas = monthNow;
        if (shift === 0)
            return;
        shift -= by;
        roll.value -= by;
        roll.to -= by;
    }
    function go(to) {
        if (to === shift)
            return;
        shift = to;
        roll.send(to, 0, 0.42, 1);
        stirred();
    }
    EnSpring { id: roll; grain: 0.002 }

    readonly property int yearDay: Math.round((Date.UTC(today.getFullYear(), today.getMonth(), today.getDate()) - Date.UTC(today.getFullYear(), 0, 0)) / 864e5)
    readonly property int yearLong: Math.round((Date.UTC(today.getFullYear() + 1, 0, 0) - Date.UTC(today.getFullYear(), 0, 0)) / 864e5)
    readonly property int remain: yearLong - yearDay

    // it opens on today, unless it had not finished leaving
    function lead(late) {
        const soft = Prefs.s.bounce;
        if (core.spring.value === 0) {
            shift = 0;
            roll.to = 0;
            roll.snap();
        }
        core.spring.send(1, late, 0.5, soft ? 0.72 : 1);
        for (let i = 0; i < orbit.count; i++) {
            const h = orbit.itemAt(i);
            h.spring.send(1, late + 0.08 + h.rank * 0.03, 0.62, soft ? 0.8 : 1);
        }
        pieces.forEach((p, i) => p.spring.send(1, late + 0.12 + i * 0.05, 0.46, soft ? 0.8 : 1));
    }
    function key(event) {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp)
            go(shift - 1);
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown)
            go(shift + 1);
        else if (event.key === Qt.Key_Home)
            go(0);
        else
            return false;
        return true;
    }

    // the path of the hours
    Rectangle {
        x: root.hub.x - width / 2
        y: root.hub.y - height / 2
        width: root.far * 2
        height: width
        radius: root.far
        color: "transparent"
        border.color: EnInk.field
        border.width: 2
        scale: 0.5 + 0.5 * core.spring.value
        opacity: core.opacity
        visible: core.visible
    }
    Repeater {
        id: orbit
        model: 12
        Rectangle {
            id: mark
            required property int index
            readonly property EnSpring spring: EnSpring { grain: 0.002 }
            // how many hours from now
            readonly property int rank: (index - root.hour % 12 + 12) % 12
            readonly property int at: (root.hour + rank) % 24
            readonly property var fact: root.sky ? root.hours[root.since + rank] || null : null
            readonly property real sx: Math.round(root.far * Math.sin(index * Math.PI / 6))
            readonly property real sy: Math.round(-root.far * Math.cos(index * Math.PI / 6))
            // out from the middle, turning less and less until it is there
            readonly property real out: spring.value
            readonly property real twist: 2.1 * (out - 1)
            objectName: "hora-" + index
            x: root.hub.x + out * (sx * Math.cos(twist) - sy * Math.sin(twist)) - width / 2
            y: root.hub.y + out * (sx * Math.sin(twist) + sy * Math.cos(twist)) - height / 2
            width: fact ? 50 : 40
            height: fact ? 58 : 40
            radius: fact ? 16 : 20
            color: rank === 0 ? EnInk.lift : EnInk.field
            visible: out > 0.01
            opacity: Math.max(0, Math.min(1, out * 1.6 - 0.3))
            EnText {
                visible: mark.fact === null
                anchors.centerIn: parent
                font.weight: Font.DemiBold
                color: mark.rank === 0 ? EnInk.fg : EnInk.fg2
                text: Prefs.s.clock24 ? mark.at : mark.at % 12 || 12
            }
            Column {
                visible: mark.fact !== null
                anchors.centerIn: parent
                EnTag { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 10; color: EnInk.fg2; text: mark.rank === 0 ? "Ahora" : Prefs.s.clock24 ? root.two(mark.at) + " h" : (mark.at % 12 || 12) + (mark.at < 12 ? " AM" : " PM") }
                Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: root.sign(mark.fact ? mark.fact.icon : ""); size: 19; filled: true; ink: EnInk.sel }
                EnText { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 12; font.weight: Font.DemiBold; text: mark.fact ? root.warm(mark.fact.temp) : "" }
            }
        }
    }

    Item {
        id: core
        readonly property EnSpring spring: EnSpring { grain: 0.002 }
        x: root.hub.x - 68
        y: root.hub.y - 68
        width: 136
        height: 136
        scale: 0.6 + 0.4 * spring.value
        opacity: Math.max(0, Math.min(1, spring.value * 1.4))
        visible: spring.value > 0.01
        Rectangle { anchors.centerIn: parent; width: 156; height: 156; radius: 78; color: Qt.tint(EnInk.ground, Qt.alpha(EnInk.sel, 0.16)) }
        // the hand: where the day goes among its hours
        Item {
            anchors.centerIn: parent
            rotation: (root.hour % 12 + root.today.getMinutes() / 60) * 30 - 60 * (1 - core.spring.value)
            Rectangle { x: -4; y: -94; width: 8; height: 8; radius: 4; color: EnInk.sel }
        }
        Rectangle { anchors.fill: parent; radius: 68; color: EnInk.sel }
        Column {
            anchors.centerIn: parent
            EnTag { anchors.horizontalCenter: parent.horizontalCenter; color: EnInk.inkOnSel; text: root.big(root.es.dayName(root.today.getDay(), Locale.LongFormat)) }
            EnText {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: 36
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                color: EnInk.inkOnSel
                text: (Prefs.s.clock24 ? root.two(root.hour) : root.hour % 12 || 12) + ":" + root.two(root.today.getMinutes())
            }
            EnTag { anchors.horizontalCenter: parent.horizontalCenter; color: EnInk.inkOnSel; text: root.today.getDate() + " de " + root.es.monthName(root.today.getMonth(), Locale.LongFormat) }
        }
    }

    readonly property real column: 389
    readonly property real cell: 37
    Piece {
        id: title
        x: root.column
        y: 22
        width: root.cell * 7
        height: 32
        Row {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            EnText { objectName: "mes"; font.pixelSize: 17; font.weight: Font.Bold; text: root.big(root.es.monthName(root.shown.getMonth(), Locale.LongFormat)) }
            EnText { font.pixelSize: 17; quiet: true; text: root.shown.getFullYear() }
        }
        Row {
            anchors.right: parent.right
            spacing: 4
            EnRound { objectName: "mes-hoy"; visible: root.shift !== 0; width: 32; height: 32; icon: "today"; onClicked: root.go(0) }
            EnRound { objectName: "mes-antes"; width: 32; height: 32; icon: "chevron_left"; onClicked: root.go(root.shift - 1) }
            EnRound { objectName: "mes-después"; width: 32; height: 32; icon: "chevron_right"; onClicked: root.go(root.shift + 1) }
        }
    }
    Piece {
        id: letters
        x: root.column
        y: 64
        width: root.cell * 7
        height: 18
        Repeater {
            model: 7
            EnTag {
                required property int index
                x: index * root.cell
                width: root.cell
                horizontalAlignment: Text.AlignHCenter
                text: "DLMXJVS"[(index + root.weekStart) % 7]
            }
        }
    }
    Piece {
        id: month
        objectName: "días"
        x: root.column
        y: 84
        width: root.cell * 7
        height: 198
        clip: true
        WheelHandler {
            property real owed: 0
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                owed += event.angleDelta.y;
                const steps = Math.trunc(owed / 120);
                owed -= steps * 120;
                root.go(root.shift - steps);
            }
        }
        // Two sheets are enough: the one that goes and the one that comes. Each
        // takes every other month, so it only changes while it is out of sight.
        Repeater {
            model: 2
            Item {
                id: sheet
                required property int index
                readonly property int base: Math.floor(roll.value)
                readonly property int turn: base + (Math.abs(base % 2) === index ? 0 : 1)
                readonly property real off: turn - roll.value
                readonly property int day1: 1 - (new Date(root.today.getFullYear(), root.today.getMonth() + turn, 1).getDay() - root.weekStart + 7) % 7
                x: off * width
                width: month.width
                height: month.height
                visible: Math.abs(off) < 1
                opacity: 1 - Math.abs(off)
                // always six weeks, so nothing jumps from month to month
                Repeater {
                    model: 42
                    Item {
                        id: day
                        required property int index
                        readonly property date when: new Date(root.today.getFullYear(), root.today.getMonth() + sheet.turn, sheet.day1 + index)
                        readonly property bool mine: when.getMonth() === ((root.today.getMonth() + sheet.turn) % 12 + 12) % 12
                        readonly property bool now: sheet.turn === 0 && mine && when.getDate() === root.today.getDate()
                        x: index % 7 * root.cell
                        y: Math.floor(index / 7) * 33
                        width: root.cell
                        height: 33
                        Rectangle { visible: day.now; anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: EnInk.sel }
                        EnText {
                            anchors.centerIn: parent
                            opacity: day.mine ? 1 : 0.45
                            font.weight: day.now ? Font.Bold : Font.Normal
                            font.features: { "tnum": 1 }
                            color: day.now ? EnInk.inkOnSel : !day.mine ? EnInk.fg3 : day.when.getDay() % 6 === 0 ? EnInk.fg2 : EnInk.fg
                            text: day.when.getDate()
                        }
                    }
                }
            }
        }
    }
    Piece {
        id: foot
        x: root.column
        y: 298
        width: root.cell * 7
        height: 60
        Rectangle { anchors.fill: parent; radius: 16; color: EnInk.field }
        Glyph { x: 16; anchors.verticalCenter: parent.verticalCenter; name: root.now ? root.sign(root.now.icon) : "event"; size: 28; filled: true; ink: EnInk.sel }
        Column {
            x: 56
            width: parent.width - x - 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            EnText { objectName: "pie"; width: parent.width; font.weight: Font.DemiBold; text: root.now ? root.big([root.now.temperature || root.warm(root.now.temp), root.mood(root.now.icon)].filter(w => w).join(", ")) || "Clima" : root.remain === 0 ? "Último día del año" : (root.remain === 1 ? "Falta 1 día" : "Faltan " + root.remain + " días") + " para " + (root.today.getFullYear() + 1) }
            EnTag { objectName: "pie-nota"; width: parent.width; text: !root.sky ? "Día " + root.yearDay + " de " + root.yearLong : root.first && root.warm(root.first.hi) && root.warm(root.first.lo) ? "Máxima " + root.warm(root.first.hi) + ", mínima " + root.warm(root.first.lo) : Ryoku.Weather.city }
        }
    }
}
