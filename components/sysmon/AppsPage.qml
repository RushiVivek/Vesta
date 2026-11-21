import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/sysmon.js" as M
import "../../services/lib/units.js" as U

// The Apps page: the user's processes grouped by app (Apps, then
// Background), sortable by Name / CPU / RAM, filtered by the search field
// (typing anywhere goes there). ↑/↓ move, → / ← open and close a group,
// Enter toggles it, Delete asks the selected app or process to close,
// Shift+Delete force-kills it, Esc clears the search. The selection stays on
// the same app or process while the list reshuffles.
Item {
    id: root

    property bool shown: false

    // Kept across opens.
    property string sortBy: "cpu"
    property bool sortDesc: true
    // Reset on each open.
    property var expanded: ({})
    property string query: ""
    property string selectedKey: ""

    // M.flatten rows, and the same rows by key (sections keyed "sec:<name>").
    property var rows: []
    property var byKey: ({})
    // Refreshed with the list (once a second), for the "still running" note.
    property real now: Date.now()
    // { row key: ms } of kills that failed; { "pid,pid": row key } in flight.
    property var failedAt: ({})
    property var pending: ({})

    Binding {
        target: Processes
        property: "wanted"
        value: root.shown
    }

    // The process the details strip describes (M.detailProc), or null.
    readonly property var selectedRow: byKey[selectedKey] ?? null
    readonly property var detail: selectedRow && selectedRow.type !== "section"
        ? M.detailProc(groupFor(selectedRow), selectedRow.type === "proc" ? selectedRow.proc : null) : null

    Binding {
        target: Processes
        property: "cmdlinePid"
        value: root.detail?.pid ?? 0
    }

    function focusInput() {
        input.forceActiveFocus();
    }

    function rowKey(r) {
        return r.key ?? ("sec:" + r.section);
    }

    // Apps show their desktop entry's name and icon; background groups a
    // generic icon.
    function display(g) {
        if (g.section !== "apps")
            return Object.assign({}, g, { icon: Quickshell.iconPath("application-x-executable") });
        const e = DesktopEntries.heuristicLookup(g.appClass);
        return Object.assign({}, g, {
            name: e?.name ?? g.appClass,
            icon: Quickshell.iconPath(e?.icon ?? g.appClass.toLowerCase(), "application-x-executable")
        });
    }

    function refresh() {
        now = Date.now();
        const sorted = M.sortGroups(Processes.groups.map(display), sortBy, sortDesc);
        const next = M.flatten(M.filterGroups(sorted, query), expanded, query);
        selectedKey = M.selectAfterRefresh(rows, next, selectedKey);
        const map = {};
        for (const r of next)
            map[rowKey(r)] = r;
        // Close requests and failures are forgotten once their row is gone.
        const asked = {};
        for (const k in Processes.askedAt)
            if (k in map)
                asked[k] = Processes.askedAt[k];
        Processes.askedAt = asked;
        byKey = map;
        rows = next;
        sync(next);
    }

    // Updates the ListModel in place (remove, move, insert by key), so rows
    // that stay keep their delegate and rows that go can fade out.
    function sync(next) {
        const keys = next.map(rowKey);
        const want = {};
        for (const k of keys)
            want[k] = true;
        for (let i = model.count - 1; i >= 0; i--)
            if (!want[model.get(i).key])
                model.remove(i);
        for (let i = 0; i < keys.length; i++) {
            if (i < model.count && model.get(i).key === keys[i])
                continue;
            let from = -1;
            for (let j = i + 1; j < model.count; j++)
                if (model.get(j).key === keys[i]) {
                    from = j;
                    break;
                }
            if (from !== -1)
                model.move(from, i, 1);
            else
                model.insert(i, { key: keys[i], type: next[i].type });
        }
    }

    function groupFor(r) {
        return r.type === "group" ? r.group : byKey[r.parent]?.group;
    }

    function setExpanded(key, open) {
        const next = Object.assign({}, expanded);
        next[key] = open;
        expanded = next;
    }

    function kill(key, force) {
        const r = byKey[key];
        if (!r || r.type === "section")
            return;
        const pids = M.killTargets(groupFor(r), r.type === "proc" ? r.proc : null, force);
        if (pids.length === 0)
            return;
        const p = Object.assign({}, pending);
        p[pids.join(",")] = key;
        pending = p;
        if (!force) {
            const asked = Object.assign({}, Processes.askedAt);
            asked[key] = Date.now();
            Processes.askedAt = asked;
        }
        Processes.kill(pids, force);
    }

    function noteFor(key) {
        if (failedAt[key] !== undefined && now - failedAt[key] < 3000)
            return "Couldn't end it";
        const asked = Processes.askedAt[key];
        if (asked !== undefined && M.stillRunning(asked, now, key in byKey))
            return "Still running: Shift+Delete to force";
        return "";
    }

    function moveLeft() {
        const r = byKey[selectedKey];
        if (!r)
            return;
        if (r.type === "proc")
            selectedKey = r.parent;
        else if (expanded[selectedKey])
            setExpanded(selectedKey, false);
    }

    Connections {
        target: Processes
        function onGroupsChanged() {
            root.refresh();
        }
        function onFailed(pids) {
            const key = root.pending[pids.join(",")];
            if (key === undefined)
                return;
            const f = Object.assign({}, root.failedAt);
            f[key] = Date.now();
            root.failedAt = f;
        }
    }

    // Each opening starts unfiltered, closed and unselected.
    Connections {
        target: SysmonPanel
        function onShowingChanged() {
            if (!SysmonPanel.showing)
                return;
            root.expanded = {};
            root.query = "";
            root.selectedKey = "";
            root.failedAt = {};
            root.pending = {};
            Processes.askedAt = {};
            menu.key = "";
        }
    }

    onSortByChanged: refresh()
    onSortDescChanged: refresh()
    // A new search selects the first row that itself matches (never a group
    // shown only for one of its processes), so the selection never sits on
    // a row left over from the last search.
    onQueryChanged: {
        refresh();
        selectedKey = M.firstMatch(rows, query);
    }
    onExpandedChanged: refresh()
    onSelectedKeyChanged: {
        for (let i = 0; i < model.count; i++)
            if (model.get(i).key === selectedKey) {
                list.positionViewAtIndex(i, ListView.Contain);
                break;
            }
    }

    // ── search ──

    ModeFrame {
        id: search
        role: "control"
        borderWidth: 0
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 12
        height: 40
        radius: Theme.corner(height / 2)
        color: Theme.surface

        Text {
            id: glass
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: "󰍉"
            color: search.muted
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        TextInput {
            id: input
            anchors.left: glass.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            text: root.query
            onTextEdited: root.query = text
            color: search.foreground
            selectionColor: Theme.accent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            activeFocusOnTab: false
            focus: true

            Text {
                visible: input.text === ""
                text: "Search apps or PID…"
                color: search.muted
                font: input.font
            }

            Keys.onPressed: event => {
                const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                const r = root.byKey[root.selectedKey];
                event.accepted = true;
                switch (event.key) {
                case Qt.Key_Escape:
                    if (menu.key !== "")
                        menu.key = "";
                    else if (root.query !== "")
                        root.query = "";
                    else
                        event.accepted = false;   // the window closes
                    break;
                case Qt.Key_Down:
                    root.selectedKey = M.step(root.rows, root.selectedKey, 1);
                    break;
                case Qt.Key_Up:
                    root.selectedKey = M.step(root.rows, root.selectedKey, -1);
                    break;
                case Qt.Key_Right:
                    if (r?.type === "group")
                        root.setExpanded(root.selectedKey, true);
                    break;
                case Qt.Key_Left:
                    root.moveLeft();
                    break;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    if (r?.type === "group")
                        root.setExpanded(root.selectedKey, !root.expanded[root.selectedKey]);
                    break;
                case Qt.Key_Delete:
                    root.kill(root.selectedKey, shift);
                    break;
                default:
                    event.accepted = false;   // typing, and Tab for the window
                }
            }
        }
    }

    // ── column headers ──

    Item {
        id: header
        anchors.top: search.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 12
        height: 24

        component SortLabel: Text {
            required property string column
            required property string label
            text: label + (root.sortBy === column ? (root.sortDesc ? " ▾" : " ▴") : "")
            color: root.sortBy === column ? Theme.text : Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.weight: Font.DemiBold
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    const s = M.nextSort(root.sortBy, root.sortDesc, parent.column);
                    root.sortBy = s.by;
                    root.sortDesc = s.desc;
                }
            }
        }

        SortLabel {
            x: 62
            anchors.verticalCenter: parent.verticalCenter
            column: "name"
            label: "Name"
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 120
            anchors.verticalCenter: parent.verticalCenter
            SortLabel {
                width: 80
                horizontalAlignment: Text.AlignRight
                column: "cpu"
                label: "CPU"
            }
            SortLabel {
                width: 80
                horizontalAlignment: Text.AlignRight
                column: "ram"
                label: "RAM"
            }
        }
    }

    // ── the list ──

    ListModel {
        id: model
    }

    ListView {
        id: list
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: details.visible ? details.top : hint.top
        anchors.topMargin: 4
        anchors.bottomMargin: 8
        clip: true
        spacing: 6
        model: model
        boundsBehavior: Flickable.StopAtBounds

        remove: Transition {
            NumberAnimation {
                property: "opacity"
                to: 0
                duration: Settings.reduceMotion ? 0 : 200 / Math.max(0.25, Settings.motionSpeed)
            }
        }

        delegate: Item {
            id: cell
            required property string key
            required property string type

            // A row being removed keeps showing what it showed while it fades.
            readonly property var live: root.byKey[key] ?? null
            property var last: null
            onLiveChanged: if (live)
                last = live
            readonly property var row: live ?? last

            width: list.width
            height: type === "section" ? 30 : processRow.height

            Text {
                visible: cell.type === "section"
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 4
                x: 4
                text: cell.row?.section === "background" ? "BACKGROUND" : "APPS"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
                font.letterSpacing: 1
                font.weight: Font.DemiBold
            }

            ProcessRow {
                id: processRow
                visible: cell.type !== "section"
                // Process rows sit indented under their group.
                x: cell.type === "proc" ? 34 : 0
                width: cell.width - x
                row: cell.type !== "section" ? cell.row : null
                group: cell.row?.type === "proc" ? (root.byKey[cell.row.parent]?.group ?? null) : null
                selected: root.selectedKey === cell.key
                open: !!root.expanded[cell.key] || !!cell.row?.group?.matchedChild
                note: root.noteFor(cell.key)
                onPicked: root.selectedKey = cell.key
                onToggled: root.setExpanded(cell.key, !root.expanded[cell.key])
                onKill: force => root.kill(cell.key, force)
                onMenu: (x, y) => {
                    const p = mapToItem(root, x, y);
                    menu.canClose = canClose;
                    menu.canForce = canForce;
                    menu.x = Math.min(p.x, root.width - menu.width);
                    menu.y = Math.min(p.y, root.height - menu.height);
                    menu.key = cell.key;
                }
            }
        }
    }

    // ── details of the selected row ──

    ModeFrame {
        id: details
        role: "control"
        borderWidth: 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: hint.top
        anchors.bottomMargin: 8
        visible: root.detail !== null
        height: info.implicitHeight + 20
        radius: Theme.radius
        color: Theme.surface

        Column {
            id: info
            x: 14
            y: 10
            width: parent.width - 28 - details.inset
            spacing: 4

            Text {
                width: parent.width
                text: {
                    const d = root.detail;
                    if (!d)
                        return "";
                    const ran = M.runningFor(d.startTicks, Processes.uptime, Processes.hz);
                    const parts = ["PID " + d.pid, "parent " + d.ppid, d.threads + (d.threads === 1 ? " thread" : " threads"), M.stateName(d.state)];
                    if (ran >= 0)
                        parts.push("running " + (U.duration(ran) || "under a minute"));
                    return parts.join("  ·  ");
                }
                elide: Text.ElideRight
                color: details.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
                font.capitalization: details.capitalization
                font.weight: details.strong ? Font.ExtraBold : Font.Normal
            }
            // The launch command, selectable to copy.
            TextEdit {
                width: parent.width
                readOnly: true
                selectByMouse: true
                wrapMode: TextEdit.WrapAnywhere
                text: Processes.cmdline !== "" ? Processes.cmdline : "[" + (root.detail?.name ?? "") + "]"
                color: details.foreground
                selectionColor: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
                font.weight: details.strong ? Font.Bold : Font.Normal
                activeFocusOnPress: false
                clip: true
                height: Math.min(implicitHeight, Theme.body(12) * 4.2)
            }
        }
    }

    Text {
        id: hint
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: "→ / ← expand  ·  Del close  ·  Shift+Del force kill  ·  click a column to sort"
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(11)
    }

    // A click anywhere else closes the menu.
    MouseArea {
        anchors.fill: parent
        visible: menu.key !== ""
        onClicked: menu.key = ""
    }

    KillMenu {
        id: menu
        onChose: force => {
            root.kill(key, force);
            key = "";
        }
    }
}
