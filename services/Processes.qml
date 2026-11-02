pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/sysmon.js" as M

// The user's processes, grouped by app (lib/sysmon.js), read once a second
// but only while the Apps page shows them (`wanted`); and the kills it asks
// for. One reader process per refresh, not one per pid.
Singleton {
    id: root

    property bool wanted: false
    // Group[] from M.group, unsorted.
    readonly property var groups: _groups
    property var _groups: []
    // The shell's own pid, never signalled.
    property int selfPid: 0
    // { group or proc key: ms } of close requests, set by the page, so a row
    // can say it's still running.
    property var askedAt: ({})

    signal failed(var pids)

    property var prev: null

    onWantedChanged: if (!wanted) {
        prev = null;
        _groups = [];
    }

    readonly property string script: decodeURIComponent(Qt.resolvedUrl("lib/procs.sh").toString().replace(/^file:\/\//, ""))

    function kill(pids: var, force: bool) {
        const argv = M.killArgv(pids, force);
        if (!argv)
            return;
        const p = killer.createObject(root, { command: argv, pids: pids });
        p.running = true;
    }

    Component {
        id: killer
        Process {
            property var pids: []
            onExited: code => {
                if (code !== 0)
                    root.failed(pids);
                destroy();
            }
        }
    }

    Timer {
        interval: 1000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!reader.running) reader.running = true
    }

    Process {
        id: reader
        command: ["sh", root.script]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.wanted)
                    return;
                let body = text;
                const m = body.match(/^self (\d+)\n/);
                if (m) {
                    root.selfPid = Number(m[1]);
                    body = body.slice(m[0].length);
                }
                const table = M.parseTable(body);
                const shares = M.cpuShares(root.prev, table);
                root.prev = table;
                const windows = Windows.list.map(w => ({ pid: w.pid, appClass: w.appClass }));
                root._groups = M.group(table.procs, windows, shares, root.selfPid);
            }
        }
    }
}
