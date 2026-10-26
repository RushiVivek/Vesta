import QtQuick
import QtTest
import "../services/lib/schedule.js" as S

TestCase {
    name: "Schedule"

    function test_minutes() {
        compare(S.minutes("07:30"), 450);
        compare(S.minutes("7:3"), -1);
        compare(S.minutes("25:00"), -1);
        compare(S.minutes(""), -1);
        compare(S.minutes("23:59"), 1439);
    }
    function test_inWindowWraps() {
        compare(S.inWindow("22:00", "07:00", 23 * 60), true);
        compare(S.inWindow("22:00", "07:00", 6 * 60 + 59), true);
        compare(S.inWindow("22:00", "07:00", 7 * 60), false);
        compare(S.inWindow("22:00", "07:00", 12 * 60), false);
    }
    function test_inWindowSameDay() {
        compare(S.inWindow("08:00", "17:00", 8 * 60), true);
        compare(S.inWindow("08:00", "17:00", 17 * 60), false);
    }
    function test_inWindowEmpty() {
        compare(S.inWindow("09:00", "09:00", 9 * 60), false);
        compare(S.inWindow("bad", "09:00", 9 * 60), false);
    }
    function at(h, m) {
        return new Date(2026, 0, 1, h, m, 0);
    }
    // The first look applies whatever the window says.
    function test_pollFirst() {
        compare(S.poll(null, "20:00", "07:00", at(21, 0)), { last: true, set: true });
        compare(S.poll(null, "20:00", "07:00", at(12, 0)), { last: false, set: false });
    }
    // No flip: nothing is applied, so a manual toggle holds.
    function test_pollSteady() {
        compare(S.poll(true, "20:00", "07:00", at(23, 0)), { last: true, set: null });
        compare(S.poll(false, "20:00", "07:00", at(19, 59)), { last: false, set: null });
    }
    function test_pollFlips() {
        compare(S.poll(false, "20:00", "07:00", at(20, 0)), { last: true, set: true });
        compare(S.poll(true, "20:00", "07:00", at(7, 0)), { last: false, set: false });
    }
    // Asleep across a boundary (or the clock moved): the next look after
    // waking sees the flip, however late.
    function test_pollAfterSuspend() {
        compare(S.poll(false, "20:00", "07:00", at(2, 30)), { last: true, set: true });
        // Asleep across both boundaries: no flip, nothing applied.
        compare(S.poll(false, "20:00", "07:00", at(12, 0)), { last: false, set: null });
    }
}
