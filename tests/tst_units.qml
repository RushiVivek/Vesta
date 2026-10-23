import QtQuick
import QtTest
import "../services/lib/units.js" as U

TestCase {
    name: "Units"

    function test_fractionToPercent() {
        compare(U.toPercent(0.42), 42);
    }

    function test_percentStaysPercent() {
        compare(U.toPercent(42), 42);
    }

    function test_oneIsFull() {
        compare(U.toPercent(1), 100);
    }

    function test_badValueIsZero() {
        compare(U.toPercent(undefined), 0);
        compare(U.toPercent(NaN), 0);
        compare(U.toPercent(-5), 0);
    }
}
