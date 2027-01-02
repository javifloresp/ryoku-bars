pragma Singleton
import QtQuick
import Quickshell
import shell.services as Ryoku

// The weather in the bar's own words.
Singleton {
    readonly property var now: Ryoku.Weather.current || ({})
    readonly property string says: ({ "Clear": now.isDay === false ? "Noche despejada" : "Despejado", "Cloudy": "Nublado", "Fog": "Niebla", "Thunder": "Tormenta", "Snow": "Nieve", "Rain": "Lluvia" })[Ryoku.Weather.condition] || Ryoku.Weather.conditionText
    // «6:45 AM» or «06:45» as minutes of the day; -1 when it is neither
    function minutes(text) {
        const m = String(text || "").match(/(\d{1,2}):(\d{2})\s*([ap])?/i);
        if (!m)
            return -1;
        const h = m[3] ? Number(m[1]) % 12 + (m[3].toLowerCase() === "p" ? 12 : 0) : Number(m[1]);
        return h * 60 + Number(m[2]);
    }
}
