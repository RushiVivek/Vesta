import QtQuick
import QtTest
import "../core/lib/registry.js" as R

TestCase {
    name: "Registry"

    function test_absentMeansAll() {
        compare(R.select(["a", "b"], undefined, ["a"]), ["a", "b"]);
    }

    function test_normalAlwaysSelected() {
        compare(R.select(["normal", "x"], ["x"], ["normal"]), ["normal", "x"]);
    }

    function test_unknownNamesDropped() {
        compare(R.select(["normal", "x"], ["x", "nope"], ["normal"]), ["normal", "x"]);
    }

    function test_keepsCanonicalOrder() {
        compare(R.select(["a", "b", "c"], ["c", "a"], []), ["a", "c"]);
    }

    function test_nonListMeansAll() {
        compare(R.select(["bar", "baz"], "foobar", []), ["bar", "baz"]);
    }

    function test_quickSettingsIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("quicksettings") !== -1, true);
    }

    function test_idleIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("idle") !== -1, true);
    }

    function test_settingsIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("settings") !== -1, true);
    }

    function test_wallpaperIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("wallpaper") !== -1, true);
    }

    function test_overviewComponents() {
        compare(R.select(R.ALL_COMPONENTS, ["overview", "hotcorners"], []), ["overview", "hotcorners"]);
    }

    function test_phoneIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("phone") !== -1, true);
    }

    function test_sysmonIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("sysmon") !== -1, true);
    }

    function test_specialsIsAComponent() {
        compare(R.ALL_COMPONENTS.indexOf("specials") !== -1, true);
    }

    function test_spidermanIsAMode() {
        compare(R.ALL_MODES.indexOf("spiderman") !== -1, true);
    }
}
