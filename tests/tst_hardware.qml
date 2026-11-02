import QtQuick
import QtTest
import "../services/lib/hardware.js" as H

// Parsing for the system monitor's Hardware page (services/lib/hardware.js).
TestCase {
    name: "Hardware"

    readonly property string sample: "hwmon coretemp temp1_input 65000\nhwmon coretemp temp2_input 60000\nhwmon hp fan1_input 1104\nhwmon hp fan2_input 0\n"
        + "hwmon nvme temp1_input 46850\nhwmon acpitz temp1_input 50000\ngpu active\n"
        + "df /dev/nvme0n1p5 / 59000000 104000000\ndf /dev/nvme0n1p8 /home 199000000 286000000\ndf /dev/nvme0n1p5 /var/x 1 2\n"

    function test_parseHardware() {
        const h = H.parseHardware(sample);
        compare(h.cpuTemp, 65);
        compare(h.fans, [1104]);
        compare(h.nvmeTemp, 47);
        compare(h.disks.map(d => d.mount), ["/", "/home"]);
        compare(h.disks[0].usedKb, 59000000);
    }

    function test_parseHardwareGpu() {
        compare(H.parseHardware("gpu suspended\n").gpu, "asleep");
        compare(H.parseHardware("gpu active\n").gpu, "awake");
        compare(H.parseHardware("gpu none\n").gpu, "none");
        compare(H.parseHardware("").gpu, "none");
        compare(H.parseHardware("").cpuTemp, -1);
        compare(H.parseHardware("hwmon k10temp temp1_input 71500\n").cpuTemp, 72);
    }

    function test_parseNvidia() {
        compare(H.parseNvidia("37, 60, 11, 4096\n"), { util: 37, temp: 60, vramUsedMb: 11, vramTotalMb: 4096 });
    }

    function test_parseNvidiaBad() {
        compare(H.parseNvidia("NVIDIA-SMI has failed because it couldn't communicate with the NVIDIA driver."), null);
        compare(H.parseNvidia("[N/A], 60, 11, 4096"), null);
        compare(H.parseNvidia(""), null);
    }

    function test_cpuMhzAndSwap() {
        compare(H.cpuMhz("cpu MHz\t\t: 1000.5\nx\ncpu MHz\t\t: 3000.5\n"), 2001);
        compare(H.cpuMhz(""), -1);
        compare(H.swap("SwapTotal: 100 kB\nSwapFree: 40 kB\n"), { usedKb: 60, totalKb: 100 });
        compare(H.swap("nothing"), null);
    }

    function test_pushHistory() {
        const a = [1, 2, 3];
        compare(H.pushHistory(a, 4, 3), [2, 3, 4]);
        compare(a, [1, 2, 3]);
        compare(H.pushHistory([], 1).length, 1);
    }

    function test_isHot() {
        verify(H.isHot("cpu", 85));
        verify(!H.isHot("cpu", 84));
        verify(H.isHot("gpu", 80));
        verify(H.isHot("nvme", 80));
        verify(!H.isHot("nvme", 79));
    }
}
