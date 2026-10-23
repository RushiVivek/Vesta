pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/sysstats.js" as S

// CPU, memory and temperature, read every 2 s but only while something
// shows them (`wanted`), so they cost nothing the rest of the time.
Singleton {
    id: root

    property bool wanted: false
    // 0..1, or -1 until two readings exist.
    property real cpu: -1
    property string memory: ""
    // °C, or -1 when no sensor can be read.
    property int temp: -1

    property var lastCpu: null

    onWantedChanged: if (!wanted) lastCpu = null

    Timer {
        interval: 2000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            thermal.running = true;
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
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: {
            const m = S.memory(text());
            root.memory = m ? S.memLabel(m.usedKb, m.totalKb) : "";
        }
    }

    Process {
        id: thermal
        command: ["sh", "-c", "for z in /sys/class/thermal/thermal_zone*; do echo \"$(cat $z/type) $(cat $z/temp)\"; done 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: root.temp = S.pickTemp(text.split("\n").filter(l => l !== ""))
        }
    }
}
