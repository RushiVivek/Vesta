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
    function test_msToNextBoundary() {
        compare(S.msToNextBoundary("20:00", "07:00", new Date(2026, 0, 1, 19, 59, 0)), 60000);
        compare(S.msToNextBoundary("20:00", "07:00", new Date(2026, 0, 1, 23, 0, 0)), 8 * 3600000);
        compare(S.msToNextBoundary("20:00", "07:00", new Date(2026, 0, 1, 20, 0, 0)), 11 * 3600000);
    }
}
