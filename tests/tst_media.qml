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

    function test_musicKey() {
        const K = { space: 1, left: 2, right: 3, tab: 4, s: 5, r: 6 };
        compare(M.musicKey(5, false, K), "shuffle");
        compare(M.musicKey(6, false, K), "repeat");
        compare(M.musicKey(1, false, K), "toggle");
        compare(M.musicKey(2, false, K), "back5");
        compare(M.musicKey(3, false, K), "ahead5");
        compare(M.musicKey(2, true, K), "previous");
        compare(M.musicKey(3, true, K), "next");
        compare(M.musicKey(4, false, K), "tab");
        compare(M.musicKey(9, false, K), "");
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
