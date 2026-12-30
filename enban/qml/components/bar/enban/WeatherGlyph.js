.pragma library
// Ryoku's weather codes (wx-*) as Material Symbols names.
function name(icon) {
    var k = String(icon || "").replace(/^wx-/, "");
    var map = {
        "clear-day": "sunny", "clear-night": "clear_night",
        "partly-cloudy-day": "partly_cloudy_day", "partly-cloudy-night": "partly_cloudy_night",
        "cloudy": "cloud", "overcast": "cloud", "fog": "foggy", "mist": "foggy",
        "drizzle": "rainy_light", "rain-light": "rainy_light", "rain": "rainy", "rain-heavy": "rainy_heavy",
        "sleet": "weather_mix", "hail": "weather_hail", "snow-light": "weather_snowy", "snow": "weather_snowy",
        "snow-heavy": "snowing_heavy", "thunderstorm": "thunderstorm", "windy": "air",
        "sunrise": "wb_twilight", "sunset": "wb_twilight", "humidity": "humidity_percentage", "uv-index": "wb_sunny"
    };
    return map[k] || "thermostat";
}
