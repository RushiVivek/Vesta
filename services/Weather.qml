pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/weather.js" as W

// The weather for the city picked in Settings → Phone, from Open-Meteo. It's
// only fetched while something shows it (`wantedBy` > 0: the Weather app,
// the home screen's line) and the last reading is over 30 minutes old;
// nothing polls while the phone is closed. The last reading is kept in
// ~/.cache/vesta/weather.json so it shows at once next time.
Singleton {
    id: root

    readonly property bool set: Settings.weatherPlace !== ""
    // { now, hours, days } (lib/weather.js), or null.
    property var data: null
    property real fetchedAt: 0
    // "idle", "loading", "ok" or "error" (the last reading, if any, stays).
    property string state: "idle"
    property int wantedBy: 0

    // City search for settings: [{ name, label, lat, lon }].
    property var results: []
    property bool searching: false

    onWantedByChanged: check()

    function cacheOk(c: var): bool {
        return c !== null && c.lat === Settings.weatherLat && c.lon === Settings.weatherLon && c.units === Settings.weatherUnits;
    }

    function check() {
        if (!set || wantedBy <= 0 || fetcher.running || !Settings.ready)
            return;
        if (W.isStale({ fetchedAt: fetchedAt, lat: shownLat, lon: shownLon, units: shownUnits }, Date.now(), Settings.weatherLat, Settings.weatherLon, Settings.weatherUnits))
            fetch();
    }

    function fetch() {
        state = "loading";
        asked = { lat: Settings.weatherLat, lon: Settings.weatherLon, units: Settings.weatherUnits };
        fetcher.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "10", "-A", "Vesta shell", "--url",
            W.forecastUrl(asked.lat, asked.lon, asked.units)];
        fetcher.running = true;
    }

    // What the shown reading is for.
    property real shownLat: 0
    property real shownLon: 0
    property string shownUnits: ""
    property var asked: null

    function search(name: string) {
        const url = W.geocodeUrl(name);
        if (url === "")
            return;
        searching = true;
        results = [];
        finder.command = ["curl", "-fsS", "--proto", "=https", "--max-time", "10", "-A", "Vesta shell", "--url", url];
        finder.running = true;
    }

    function choose(place: var) {
        Settings.weatherPlace = place.label;
        Settings.weatherLat = place.lat;
        Settings.weatherLon = place.lon;
        results = [];
        Qt.callLater(check);
    }

    function forget() {
        Settings.weatherPlace = "";
        data = null;
        fetchedAt = 0;
        state = "idle";
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            id: forecast
        }
        onExited: code => {
            const f = code === 0 ? W.parseForecast(forecast.text) : null;
            if (f === null) {
                root.state = "error";
                return;
            }
            root.data = f;
            root.fetchedAt = Date.now();
            root.shownLat = root.asked.lat;
            root.shownLon = root.asked.lon;
            root.shownUnits = root.asked.units;
            root.state = "ok";
            cache.setText(JSON.stringify({ fetchedAt: root.fetchedAt, lat: root.shownLat, lon: root.shownLon, units: root.shownUnits, data: f }) + "\n");
            // Settings changed while it was fetching: fetch for them now.
            root.check();
        }
    }

    Process {
        id: finder
        stdout: StdioCollector {
            id: found
        }
        onExited: code => {
            root.results = code === 0 ? W.parseGeocode(found.text) : [];
            root.searching = false;
        }
    }

    // While shown, look again every 5 minutes (it only fetches when stale).
    Timer {
        interval: 300000
        repeat: true
        running: root.wantedBy > 0 && root.set
        onTriggered: root.check()
    }

    Connections {
        target: Settings
        function onWeatherLatChanged() {
            Qt.callLater(root.check);
        }
        function onWeatherUnitsChanged() {
            Qt.callLater(root.check);
        }
        function onReadyChanged() {
            root.load();
        }
    }

    // The saved reading, shown at once if it's for the same place and units.
    function load() {
        if (!Settings.ready)
            return;
        let c = null;
        try {
            c = JSON.parse(cache.text());
        } catch (e) {}
        if (c && typeof c === "object" && cacheOk(c) && c.data) {
            data = c.data;
            fetchedAt = c.fetchedAt;
            shownLat = c.lat;
            shownLon = c.lon;
            shownUnits = c.units;
            state = "ok";
        }
        check();
    }

    FileView {
        id: cache
        path: Paths.cacheDir + "/weather.json"
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        Quickshell.execDetached(["mkdir", "-p", Paths.cacheDir]);
        load();
    }
}
