import QtQuick
import qs.core
import "../../services/lib/overview.js" as O
import "../../services/lib/hotcorners.js" as H

// Overview and Alt+Tab: the grid's shape, where Alt+Tab starts, and what each
// screen corner does. Every section is shown only when its component is
// installed. Values are shown through the components' own normalising, so a
// hand-edited junk value shows the defaults.
Page {
    id: root

    title: "Overview"

    readonly property bool hasOverview: Registry.components.includes("overview")
    readonly property bool hasCorners: Registry.components.includes("hotcorners")
    readonly property var cfg: O.normalize({
        gridMode: Settings.overviewGridMode,
        gridCols: Settings.overviewGridCols,
        gridRows: Settings.overviewGridRows,
        altTabScope: Settings.altTabScope
    })
    readonly property var corners: H.normalizeCorners(Settings.hotCorners)
    readonly property var cornerNames: [
        { id: "topLeft", name: "Top left" },
        { id: "topRight", name: "Top right" },
        { id: "bottomLeft", name: "Bottom left" },
        { id: "bottomRight", name: "Bottom right" }
    ]
    readonly property var actions: [
        { id: "none", name: "Nothing" },
        { id: "focus", name: "Focus view", overview: true },
        { id: "grid", name: "Grid view", overview: true },
        { id: "special", name: "Special workspace" },
        { id: "app", name: "App" },
        { id: "command", name: "Command" }
    ].filter(a => !a.overview || hasOverview)

    // An action that needs a name/entry/command reads back as Nothing until
    // one is typed, so choosing it first would snap straight back. The choice
    // waits here (corner -> action) and is written together with the first
    // non-empty argument; the row shows it meanwhile.
    property var pending: ({})

    function needsArg(action: string): bool {
        return action === "special" || action === "app" || action === "command";
    }
    function shownAction(corner: string): string {
        return pending[corner] ?? corners[corner].action;
    }
    function setPending(corner: string, action: string) {
        const p = Object.assign({}, pending);
        if (action === "")
            delete p[corner];
        else
            p[corner] = action;
        pending = p;
    }

    // Writes the whole normalised object with one corner changed (a fresh
    // object, so the setting saves).
    function writeCorner(corner: string, action: string, arg: string) {
        const next = H.normalizeCorners(Settings.hotCorners);
        next[corner] = { action: action, arg: arg };
        Settings.hotCorners = next;
    }
    // Changing the action's type clears the text (an app name must never
    // turn into a command by accident); picking the same action again keeps it.
    function pickAction(corner: string, action: string) {
        if (action === shownAction(corner))
            return;
        if (needsArg(action)) {
            setPending(corner, action);
            if (corners[corner].action !== "none")
                writeCorner(corner, "none", "");
            return;
        }
        setPending(corner, "");
        writeCorner(corner, action, "");
    }
    // The choices for a corner; a current Focus/Grid that this install can't
    // offer is listed (so it reads sensibly) but only as the current value.
    function actionsFor(current: string) {
        if (hasOverview || (current !== "focus" && current !== "grid"))
            return actions;
        return actions.concat([{ id: current, name: (current === "focus" ? "Focus view" : "Grid view") + " (needs overview)" }]);
    }
    function commitArg(corner: string, arg: string) {
        const action = shownAction(corner);
        if (!needsArg(action) || arg === corners[corner].arg && pending[corner] === undefined)
            return;
        // An emptied field switches the corner off (the pending choice stays).
        if (arg !== "")
            setPending(corner, "");
        writeCorner(corner, action, arg);
    }

    Section {
        visible: root.hasOverview
        title: "Grid"
    }
    ChoiceRow {
        visible: root.hasOverview
        label: "Layout"
        model: [
            { id: "auto", name: "Auto" },
            { id: "fixed", name: "Fixed" }
        ]
        current: root.cfg.gridMode
        onPicked: id => Settings.overviewGridMode = id
    }
    NumberRow {
        visible: root.hasOverview && root.cfg.gridMode === "fixed"
        label: "Columns"
        value: root.cfg.gridCols
        from: 1
        to: 6
        step: 1
        onEdited: v => Settings.overviewGridCols = v
    }
    NumberRow {
        visible: root.hasOverview && root.cfg.gridMode === "fixed"
        label: "Rows"
        value: root.cfg.gridRows
        from: 1
        to: 4
        step: 1
        onEdited: v => Settings.overviewGridRows = v
    }

    Section {
        visible: root.hasOverview
        title: "Alt+Tab"
    }
    ChoiceRow {
        visible: root.hasOverview
        label: "Starts with"
        model: [
            { id: "all", name: "All workspaces" },
            { id: "workspace", name: "This workspace" }
        ]
        current: root.cfg.altTabScope
        onPicked: id => Settings.altTabScope = id
    }

    Section {
        visible: root.hasCorners
        title: "Hot corners"
    }
    Repeater {
        model: root.hasCorners ? root.cornerNames : []

        Column {
            id: corner
            required property var modelData
            readonly property string action: root.shownAction(modelData.id)
            width: parent?.width ?? 0
            spacing: 2

            ChoiceRow {
                label: corner.modelData.name
                model: root.actionsFor(corner.action)
                current: corner.action
                onPicked: id => root.pickAction(corner.modelData.id, id)
            }
            TextRow {
                visible: root.needsArg(corner.action)
                label: corner.action === "special" ? "Workspace name" : corner.action === "app" ? "Desktop entry" : "Command"
                text: root.corners[corner.modelData.id].arg
                placeholder: corner.action === "special" ? "e.g. scratch" : corner.action === "app" ? "e.g. org.kde.dolphin" : "e.g. kitty"
                onCommitted: t => root.commitArg(corner.modelData.id, t)
            }
        }
    }
}
