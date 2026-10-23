import QtQuick
import QtTest
import "../services/lib/icons.js" as I

TestCase {
    name: "Icons"

    function cp(icon) {
        return icon.codePointAt(0).toString(16);
    }

    function test_volume() {
        compare(cp(I.volume(0.5, true)), "f075f");   // muted wins
        compare(cp(I.volume(0, false)), "f075f");    // silent looks muted
        compare(cp(I.volume(0.15, false)), "f057f"); // low
        compare(cp(I.volume(0.5, false)), "f0580");  // medium
        compare(cp(I.volume(0.9, false)), "f057e");  // high
    }

    function test_network() {
        compare(cp(I.network("wired", 0)), "f0200");
        compare(cp(I.network("none", 0)), "f092d");
        compare(cp(I.network("wifi", 10)), "f091f");
        compare(cp(I.network("wifi", 72)), "f0925");
        compare(cp(I.network("wifi", 100)), "f0928");
    }

    function test_battery() {
        compare(cp(I.battery(50, true)), "f0084");   // charging wins
        compare(cp(I.battery(3, false)), "f007a");   // never below the 10 % icon
        compare(cp(I.battery(47, false)), "f007e");  // rounds to 50
        compare(cp(I.battery(100, false)), "f0079");
    }

    function test_brightness() {
        compare(cp(I.brightness(0.2)), "f00df");     // dim sun
        compare(cp(I.brightness(0.8)), "f00e0");     // bright sun
    }

    function test_mic() {
        compare(cp(I.mic(false)), "f036c");
        compare(cp(I.mic(true)), "f036d");
    }

    function test_media() {
        compare(cp(I.media("playPause", true)), "f03e4");   // playing: show pause
        compare(cp(I.media("playPause", false)), "f040a");
        compare(cp(I.media("next", true)), "f04ad");
        compare(cp(I.media("previous", true)), "f04ae");
        compare(cp(I.media("stop", true)), "f04db");
    }

    function test_bluetoothIcon() {
        const off = I.bluetooth(false, false);
        const on = I.bluetooth(true, false);
        const connected = I.bluetooth(true, true);
        verify(off !== on && on !== connected && off !== connected);
        compare(I.bluetooth(false, true), off);
    }
}
