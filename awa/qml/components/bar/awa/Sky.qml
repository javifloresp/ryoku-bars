pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// The weather in the bar's own words.
Singleton {
    readonly property var now: Ryoku.Weather.current || ({})
    readonly property string says: ({ "Clear": now.isDay === false ? "Noche despejada" : "Despejado", "Cloudy": "Nublado", "Fog": "Niebla", "Thunder": "Tormenta", "Snow": "Nieve", "Rain": "Lluvia" })[Ryoku.Weather.condition] || Ryoku.Weather.conditionText
    // that hour, short: «9 pm», or «21 h»
    function hour(text) {
        const m = minutes(text);
        return m < 0 ? String(text || "") : Prefs.s.clock24 ? Math.floor(m / 60) + " h" : (Math.floor(m / 60) % 12 || 12) + (m < 720 ? " am" : " pm");
    }
    // and in full: «6:45 am», or «6:45»
    function time(text) {
        const m = minutes(text);
        if (m < 0)
            return String(text || "");
        const h = Math.floor(m / 60), rest = ":" + String(m % 60).padStart(2, "0");
        return Prefs.s.clock24 ? h + rest : (h % 12 || 12) + rest + (m < 720 ? " am" : " pm");
    }
    // «kmh winds» as «km/h»
    function speedUnit(text) {
        const unit = String(text || "").replace(/\bwinds?\b/i, "").trim();
        return /^(kmh|kph|)$/i.test(unit) ? "km/h" : unit;
    }
    // «6:45 AM», «06:45» or «6 AM» as minutes of the day; -1 when it is neither
    function minutes(text) {
        const m = String(text || "").match(/(\d{1,2})(?::(\d{2}))?\s*([ap])?/i);
        if (!m)
            return -1;
        const h = m[3] ? Number(m[1]) % 12 + (m[3].toLowerCase() === "p" ? 12 : 0) : Number(m[1]);
        return h * 60 + Number(m[2] || 0);
    }
}
