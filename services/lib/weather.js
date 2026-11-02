.pragma library

// Weather from Open-Meteo (free, no key): the URLs, reading the answers, when
// a saved reading is too old, and what a WMO weather code looks like.

var STALE_MS = 1800000;

function geocodeUrl(name) {
    const n = String(name).trim();
    return n === "" ? "" : "https://geocoding-api.open-meteo.com/v1/search?name=" + encodeURIComponent(n) + "&count=6&language=en&format=json";
}

function forecastUrl(lat, lon, units) {
    return "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
        + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m"
        + "&hourly=temperature_2m,weather_code,is_day"
        + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
        + "&timezone=auto&forecast_days=7"
        + (units === "f" ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "");
}

function json(text) {
    try {
        const o = JSON.parse(text);
        return o !== null && typeof o === "object" ? o : null;
    } catch (e) {
        return null;
    }
}

// Places matching a search: { name, label ("Pune, Maharashtra, India"), lat, lon }.
function parseGeocode(text) {
    const o = json(text);
    const out = [];
    for (const r of o && Array.isArray(o.results) ? o.results : []) {
        if (!r || typeof r.name !== "string" || typeof r.latitude !== "number" || typeof r.longitude !== "number")
            continue;
        out.push({
            name: r.name,
            label: [r.name, r.admin1, r.country].filter(s => typeof s === "string" && s !== "").join(", "),
            lat: r.latitude,
            lon: r.longitude
        });
    }
    return out;
}

// A rounded number, or null (never NaN on screen).
function num(v) {
    return typeof v === "number" && isFinite(v) ? Math.round(v) : null;
}

function at(list, i) {
    return Array.isArray(list) ? list[i] : undefined;
}

// A forecast: { now, hours (up to 12, from the current hour), days }, or
// null when Open-Meteo answered with an error or nothing usable.
function parseForecast(text) {
    const o = json(text);
    if (!o || o.error || !o.current || typeof o.current !== "object")
        return null;
    const c = o.current;
    const now = { temp: num(c.temperature_2m), feels: num(c.apparent_temperature), humidity: num(c.relative_humidity_2m), wind: num(c.wind_speed_10m), code: num(c.weather_code), isDay: c.is_day !== 0 };

    const hours = [];
    const h = o.hourly || {};
    const times = Array.isArray(h.time) ? h.time : [];
    const hourNow = typeof c.time === "string" ? c.time.slice(0, 13) : "";
    let first = times.findIndex(t => typeof t === "string" && t.slice(0, 13) >= hourNow);
    for (let i = Math.max(0, first); first >= 0 && i < times.length && hours.length < 12; i++)
        hours.push({ time: String(times[i]).slice(11, 16), temp: num(at(h.temperature_2m, i)), code: num(at(h.weather_code, i)), isDay: at(h.is_day, i) !== 0 });

    const days = [];
    const d = o.daily || {};
    const dates = Array.isArray(d.time) ? d.time : [];
    for (let i = 0; i < dates.length; i++)
        days.push({ date: String(dates[i]), min: num(at(d.temperature_2m_min, i)), max: num(at(d.temperature_2m_max, i)), code: num(at(d.weather_code, i)), rain: num(at(d.precipitation_probability_max, i)) });

    return { now: now, hours: hours, days: days };
}

// Whether a saved reading { fetchedAt, lat, lon, units } needs fetching again.
function isStale(cache, nowMs, lat, lon, units) {
    return !cache || cache.lat !== lat || cache.lon !== lon || cache.units !== units || !(nowMs - cache.fetchedAt <= STALE_MS);
}

// Nerd Font (Material Design) icons.
var ICON = {
    sunny: 0xF0599, night: 0xF0594, partly: 0xF0595, nightPartly: 0xF0F31, cloudy: 0xF0590, fog: 0xF0591,
    rainy: 0xF0597, pouring: 0xF0596, snowy: 0xF0598, storm: 0xF067E
};

// A WMO weather code (and day or night) as { label, icon }.
function describe(code, isDay) {
    if (code === 0)
        return { label: "Clear", icon: isDay ? ICON.sunny : ICON.night };
    if (code === 1 || code === 2)
        return { label: "Partly cloudy", icon: isDay ? ICON.partly : ICON.nightPartly };
    if (code === 3)
        return { label: "Cloudy", icon: ICON.cloudy };
    if (code === 45 || code === 48)
        return { label: "Fog", icon: ICON.fog };
    if (code >= 51 && code <= 57)
        return { label: "Drizzle", icon: ICON.rainy };
    if (code >= 61 && code <= 67)
        return { label: "Rain", icon: ICON.rainy };
    if (code >= 71 && code <= 77)
        return { label: "Snow", icon: ICON.snowy };
    if (code >= 80 && code <= 82)
        return { label: "Showers", icon: ICON.pouring };
    if (code === 85 || code === 86)
        return { label: "Snow showers", icon: ICON.snowy };
    if (code >= 95 && code <= 99)
        return { label: "Thunderstorm", icon: ICON.storm };
    return { label: "", icon: ICON.cloudy };
}
