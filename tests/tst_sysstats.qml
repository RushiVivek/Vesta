import QtQuick
import QtTest
import "../services/lib/sysstats.js" as S

TestCase {
    name: "SysStats"

    function test_cpuSample() {
        compare(S.cpuSample("cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 1 2 3 4 5 6 7 8 9 10\n"), { idle: 850, total: 1000 });
    }

    function test_cpuSampleGarbage() {
        compare(S.cpuSample("nonsense"), null);
    }

    function test_cpuPercent() {
        compare(S.cpuPercent({ idle: 850, total: 1000 }, { idle: 900, total: 1100 }), 0.5);
    }

    function test_cpuPercentNeedsTwoSamples() {
        compare(S.cpuPercent(null, { idle: 900, total: 1100 }), -1);
        compare(S.cpuPercent({ idle: 900, total: 1100 }, { idle: 900, total: 1100 }), -1);
    }

    function test_memory() {
        compare(S.memory("MemTotal: 16000000 kB\nMemFree: 1 kB\nMemAvailable: 10000000 kB\n"), { usedKb: 6000000, totalKb: 16000000 });
        compare(S.memory("garbage"), null);
    }

    function test_pickTemp() {
        compare(S.pickTemp(["acpitz 69000", "TCPU_PCI 80000", "x86_pkg_temp 74000"]), 74);
        compare(S.pickTemp(["acpitz 69000", "TCPU_PCI 80000"]), 80);
        compare(S.pickTemp(["acpitz 69000"]), 69);
        compare(S.pickTemp(["iwlwifi_1 49000"]), 49);
        compare(S.pickTemp([]), -1);
    }

    function test_memLabel() {
        compare(S.memLabel(6396314, 16148480), "6.1 / 15.4 GB");
    }
}
