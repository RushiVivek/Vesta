import QtQuick
import QtTest
import "../services/lib/osd.js" as O

TestCase {
    name: "Osd"

    function test_brightnessLine() {
        compare(O.brightness("intel_backlight,backlight,48000,50%,96000"), 0.5);
    }

    function test_brightnessGarbage() {
        compare(O.brightness(""), -1);
        compare(O.brightness("nonsense"), -1);
        compare(O.brightness("a,b,5,x,0"), -1);
    }

    // The main keyboard is the one whose lock state counts; extra devices
    // (receivers, the video bus) report their own copies.
    function test_locksFromMainKeyboard() {
        const json = JSON.stringify({ keyboards: [
            { name: "video-bus", capsLock: false, numLock: false, main: false },
            { name: "kbd", capsLock: true, numLock: true, main: true }
        ] });
        compare(O.locks(json), { capsLock: true, numLock: true });
    }

    function test_locksWithoutMainUseAny() {
        const json = JSON.stringify({ keyboards: [
            { name: "a", capsLock: false, numLock: true, main: false },
            { name: "b", capsLock: true, numLock: false, main: false }
        ] });
        compare(O.locks(json), { capsLock: true, numLock: true });
    }

    function test_locksGarbage() {
        compare(O.locks("x"), { capsLock: false, numLock: false });
    }

    // Only a backlight is a screen brightness; an LED isn't.
    function test_brightnessIgnoresLeds() {
        compare(O.brightness("input3::capslock,leds,0,0%,1"), -1);
        compare(O.brightness("intel_backlight,backlight,48000,50%,96000"), 0.5);
    }
}
