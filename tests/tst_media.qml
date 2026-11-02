import QtQuick
import QtTest
import "../services/lib/media.js" as M

TestCase {
    name: "Media"

    function test_pick() {
        const ps = [{ dbusName: "a", isPlaying: false }, { dbusName: "b", isPlaying: true }];
        compare(M.pick(ps, ""), 1);
        compare(M.pick(ps, "a"), 0);
        compare(M.pick(ps, "gone"), 1);
        compare(M.pick([{ dbusName: "a", isPlaying: false }], ""), 0);
        compare(M.pick([], "a"), -1);
    }

    function test_real() {
        // playerctld only mirrors another player: listing it shows that one twice.
        compare(M.real({ dbusName: "org.mpris.MediaPlayer2.playerctld" }), false);
        compare(M.real({ dbusName: "org.mpris.MediaPlayer2.fooyin" }), true);
    }

    function test_progress() {
        compare(M.progress(30, 120), 0.25);
        compare(M.progress(130, 120), 1);
        compare(M.progress(10, 0), 0);
        compare(M.progress(NaN, 100), 0);
        compare(M.progress(-5, 100), 0);
    }

    function test_clock() {
        compare(M.clock(84), "1:24");
        compare(M.clock(5), "0:05");
        compare(M.clock(3725), "1:02:05");
        compare(M.clock(NaN), "0:00");
    }
}
