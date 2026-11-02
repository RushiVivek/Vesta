import QtQuick
import QtTest
import "../services/lib/weather.js" as W

TestCase {
    name: "Weather"

    function test_urls() {
        compare(W.geocodeUrl("São Paulo, BR"), "https://geocoding-api.open-meteo.com/v1/search?name=S%C3%A3o%20Paulo%2C%20BR&count=6&language=en&format=json");
        compare(W.geocodeUrl("  "), "");
        const f = W.forecastUrl(18.52, 73.86, "f");
        verify(f.startsWith("https://api.open-meteo.com/v1/forecast?latitude=18.52&longitude=73.86&current="));
        verify(f.endsWith("&forecast_days=7&temperature_unit=fahrenheit&wind_speed_unit=mph"));
        verify(W.forecastUrl(18.52, 73.86, "c").endsWith("&forecast_days=7"));
    }

    function test_parseGeocode() {
        const j = JSON.stringify({ results: [{ name: "Pune", admin1: "Maharashtra", country: "India", latitude: 18.52, longitude: 73.86 }, { name: "X", country: "Y", latitude: 1, longitude: 2 }, { name: "bad" }] });
        compare(W.parseGeocode(j)[0], { name: "Pune", label: "Pune, Maharashtra, India", lat: 18.52, lon: 73.86 });
        compare(W.parseGeocode(j)[1].label, "X, Y");
        compare(W.parseGeocode(j).length, 2);
        compare(W.parseGeocode("{}"), []);
        compare(W.parseGeocode("nope"), []);
    }

    function forecast() {
        const hours = Array.from({ length: 14 }, (_, i) => "2026-11-03T" + String(10 + i).padStart(2, "0") + ":00");
        return {
            current: { time: "2026-11-03T14:30", temperature_2m: 27.6, apparent_temperature: 29.1, relative_humidity_2m: 60, weather_code: 2, is_day: 1, wind_speed_10m: 9.4 },
            hourly: { time: hours, temperature_2m: hours.map((_, i) => 20 + i), weather_code: hours.map(() => 3), is_day: hours.map(() => 1) },
            daily: { time: ["2026-11-03"], weather_code: [61], temperature_2m_max: [30.2], temperature_2m_min: [19.8], precipitation_probability_max: [70] }
        };
    }

    function test_parseForecast() {
        const f = W.parseForecast(JSON.stringify(forecast()));
        compare(f.now, { temp: 28, feels: 29, humidity: 60, wind: 9, code: 2, isDay: true });
        compare(f.hours[0], { time: "14:00", temp: 24, code: 3, isDay: true });
        compare(f.hours.length, 10);          // only 10 slots left from 14:00
        compare(f.days[0], { date: "2026-11-03", min: 20, max: 30, code: 61, rain: 70 });
        const j = forecast();
        delete j.current.wind_speed_10m;
        j.daily.precipitation_probability_max = [null];
        const g = W.parseForecast(JSON.stringify(j));
        compare(g.now.wind, null);
        compare(g.days[0].rain, null);
        const k = forecast();
        delete k.hourly;
        compare(W.parseForecast(JSON.stringify(k)).hours, []);
        compare(W.parseForecast(JSON.stringify({ error: true, reason: "bad" })), null);
        compare(W.parseForecast("junk"), null);
        compare(W.parseForecast("{}"), null);
    }

    function test_isStale() {
        const c = { fetchedAt: 1000000, lat: 1, lon: 2, units: "c", data: {} };
        compare(W.isStale(c, 1000000 + 60000, 1, 2, "c"), false);
        compare(W.isStale(c, 1000000 + 1800001, 1, 2, "c"), true);
        compare(W.isStale(c, 1000000, 1, 2, "f"), true);
        compare(W.isStale(c, 1000000, 1.5, 2, "c"), true);
        compare(W.isStale(null, 0, 1, 2, "c"), true);
    }

    function test_describe() {
        compare(W.describe(0, true).label, "Clear");
        verify(W.describe(0, true).icon !== W.describe(0, false).icon);
        compare(W.describe(2, true).label, "Partly cloudy");
        compare(W.describe(3, true).label, "Cloudy");
        compare(W.describe(48, true).label, "Fog");
        compare(W.describe(55, true).label, "Drizzle");
        compare(W.describe(63, true).label, "Rain");
        compare(W.describe(75, true).label, "Snow");
        compare(W.describe(81, true).label, "Showers");
        compare(W.describe(86, true).label, "Snow showers");
        compare(W.describe(96, true).label, "Thunderstorm");
        compare(W.describe(42, true).label, "");
    }
}
