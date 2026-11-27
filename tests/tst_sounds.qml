import QtQuick
import QtTest
import "../core/lib/sounds.js" as S

TestCase {
    name: "Sounds"

    function opts(over) {
        const o = { file: "/x/thwip.ogg", enabled: true, muted: false, volume: 0.5, now: 10000, last: 0, cooldownMs: 1500 };
        for (const k in over)
            o[k] = over[k];
        return o;
    }

    function test_plays() {
        compare(S.command(opts({})), ["pw-play", "--volume=0.5", "/x/thwip.ogg"]);
    }

    function test_off() {
        compare(S.command(opts({ enabled: false })), []);
    }

    function test_muted() {
        compare(S.command(opts({ muted: true })), []);
    }

    function test_noFile() {
        compare(S.command(opts({ file: "" })), []);
    }

    function test_cooldown() {
        compare(S.command(opts({ now: 1400, last: 0 })), []);
        compare(S.command(opts({ now: 1500, last: 0 })), ["pw-play", "--volume=0.5", "/x/thwip.ogg"]);
    }

    // The clock stepped back (a resume, an NTP fix): the cooldown is over,
    // not hours long.
    // A caller may skip the gap (the swing): back-to-back sounds play.
    function test_noCooldown() {
        compare(S.command(opts({ now: 1000, last: 1000, cooldownMs: 0 })), ["pw-play", "--volume=0.5", "/x/thwip.ogg"]);
    }

    function test_clockBack() {
        compare(S.command(opts({ now: 500, last: 10000 })), ["pw-play", "--volume=0.5", "/x/thwip.ogg"]);
    }

    function test_volumeClamp() {
        compare(S.volume(NaN), 0.5);
        compare(S.volume(undefined), 0.5);
        compare(S.volume(-1), 0);
        compare(S.volume(3), 1);
        compare(S.volume("0.25"), 0.25);
        compare(S.command(opts({ volume: 0 })), []);
        compare(S.command(opts({ volume: 7 })), ["pw-play", "--volume=1", "/x/thwip.ogg"]);
    }
}
