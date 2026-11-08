import QtQuick
import QtTest
import "../services/lib/settingspages.js" as P
import "../core/lib/registry.js" as R

TestCase {
    name: "SettingsPages"

    function ids(list) {
        return list.map(p => p.id);
    }

    function test_alwaysShown() {
        compare(ids(P.shown([])), ["look", "displays", "audio", "nightlight", "keyboard"]);
    }

    function test_anyNeedIsEnough() {
        verify(ids(P.shown(["hotcorners"])).includes("overview"));
        verify(ids(P.shown(["overview"])).includes("overview"));
        verify(ids(P.shown(["power"])).includes("power"));
        verify(ids(P.shown(["idle"])).includes("power"));
    }

    function test_wallpaperIsNotAPage() {
        const w = P.shown(["wallpaper"]).find(p => p.id === "wallpaper");
        compare(w.file, "");
    }

    function test_specialsPageNeedsSpecials() {
        verify(ids(P.shown(["specials"])).includes("specials"));
        verify(!ids(P.shown([])).includes("specials"));
    }

    function test_phonePageNeedsPhone() {
        verify(ids(P.shown(["phone"])).includes("phone"));
        verify(!ids(P.shown(["bar"])).includes("phone"));
    }

    function test_order() {
        compare(ids(P.shown(R.ALL_COMPONENTS)), ["look", "bar", "notifications", "overview", "specials", "displays", "audio", "power", "nightlight", "keyboard", "phone", "wallpaper"]);
    }
}
