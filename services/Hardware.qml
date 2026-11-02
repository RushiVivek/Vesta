pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/hardware.js" as H
import "lib/sysstats.js" as S

// The system monitor's Hardware page: CPU, GPU, memory and disks, read once a
// second only while the page shows them (`wanted`). Starts fresh each time.
// The NVIDIA card is asked (nvidia-smi) only while it's already awake:
// asking would wake it and cost battery.
Singleton {
    id: root

    property bool wanted: false

    // 0..1, or -1 until two readings exist.
    property real cpu: -1
    // °C / MHz, or -1.
    property int cpuTemp: -1
    property int cpuMhz: -1
    property var fans: []
    // { usedKb, totalKb } or null.
    property var mem: null
    property var swap: null
    property var disks: []
    property int nvmeTemp: -1
    // state: "none", "asleep" or "awake"; the numbers -1 until read.
    property var gpu: ({ state: "none", util: -1, temp: -1, vramUsedMb: -1, vramTotalMb: -1 })
    // Up to 60 samples each, 0..1.
    property var history: ({ cpu: [], gpu: [], mem: [] })

    property var lastCpu: null
    property bool hasSmi: false

    function reset() {
        cpu = -1;
        cpuTemp = -1;
        cpuMhz = -1;
        fans = [];
        mem = null;
        swap = null;
        disks = [];
        nvmeTemp = -1;
        gpu = { state: "none", util: -1, temp: -1, vramUsedMb: -1, vramTotalMb: -1 };
        history = { cpu: [], gpu: [], mem: [] };
        lastCpu = null;
    }

    function push(key: string, value: real) {
        const next = Object.assign({}, history);
        next[key] = H.pushHistory(history[key], value, 60);
        history = next;
    }

    onWantedChanged: if (wanted) reset()

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("lib/hardware.sh").toString().replace(/^file:\/\//, ""))

    Timer {
        interval: 1000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            cpuinfo.reload();
            if (!sensors.running)
                sensors.running = true;
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        printErrors: false
        onLoaded: {
            const sample = S.cpuSample(text());
            root.cpu = S.cpuPercent(root.lastCpu, sample);
            root.lastCpu = sample;
            if (root.cpu >= 0)
                root.push("cpu", root.cpu);
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: {
            root.mem = S.memory(text());
            root.swap = H.swap(text());
            if (root.mem && root.mem.totalKb > 0)
                root.push("mem", root.mem.usedKb / root.mem.totalKb);
        }
    }

    FileView {
        id: cpuinfo
        path: "/proc/cpuinfo"
        printErrors: false
        onLoaded: root.cpuMhz = H.cpuMhz(text())
    }

    Process {
        id: sensors
        command: ["sh", root.script]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.wanted)
                    return;
                const h = H.parseHardware(text);
                root.cpuTemp = h.cpuTemp;
                root.fans = h.fans;
                root.nvmeTemp = h.nvmeTemp;
                root.disks = h.disks;
                if (h.gpu !== "awake")
                    root.gpu = { state: h.gpu, util: -1, temp: -1, vramUsedMb: -1, vramTotalMb: -1 };
                else if (root.hasSmi && !smi.running)
                    smi.running = true;
                else if (!root.hasSmi)
                    root.gpu = { state: "none", util: -1, temp: -1, vramUsedMb: -1, vramTotalMb: -1 };
            }
        }
    }

    Process {
        id: smi
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.wanted)
                    return;
                const g = H.parseNvidia(text);
                root.gpu = g ? Object.assign({ state: "awake" }, g) : { state: "awake", util: -1, temp: -1, vramUsedMb: -1, vramTotalMb: -1 };
                if (g)
                    root.push("gpu", g.util / 100);
            }
        }
    }

    // Whether nvidia-smi exists, asked once.
    Process {
        running: true
        command: ["sh", "-c", "command -v nvidia-smi"]
        onExited: code => root.hasSmi = code === 0
    }
}
