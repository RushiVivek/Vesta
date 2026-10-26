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

    function test_duration() {
        compare(U.duration(11400), "3 h 10 m");
        compare(U.duration(1500), "25 m");
        compare(U.duration(30), "");
        compare(U.duration(0), "");
        compare(U.duration(-5), "");
    }

    // File sizes in the wallpaper picker: 1024-based, one decimal under 10.
    function test_fileSize() {
        compare(U.fileSize(512), "512 B");
        compare(U.fileSize(2048), "2 KB");
        compare(U.fileSize(4.2 * 1024 * 1024), "4.2 MB");
        compare(U.fileSize(37 * 1024 * 1024), "37 MB");
        compare(U.fileSize(1.5 * 1024 * 1024 * 1024), "1.5 GB");
        compare(U.fileSize(-1), "");
        compare(U.fileSize(undefined), "");
    }
}
