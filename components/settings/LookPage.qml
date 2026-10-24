import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.core
import "../../services/lib/lists.js" as Lists

// Look: the mode, and Normal's palette, scheme and lock theme.
Page {
    id: root

    title: "Look"

    // Palette families, from the files in palettes/: "gruvbox-dark.json" and
    // "gruvbox-light.json" are one family, "gruvbox".
    property var families: []
    function readFamilies() {
        const seen = {};
        for (let i = 0; i < files.count; i++)
            seen[files.get(i, "fileName").replace(/-(dark|light)\.json$/, "")] = true;
        families = Object.keys(seen).sort();
    }

    // "gruvbox" -> "Gruvbox", "tokyo-night" -> "Tokyo night".
    function pretty(id) {
        const s = id.replace(/-/g, " ");
        return s.charAt(0).toUpperCase() + s.slice(1);
    }

    FolderListModel {
        id: files
        folder: "file://" + Paths.shellDir + "/palettes"
        nameFilters: ["*-dark.json", "*-light.json"]
        showDirs: false
        onCountChanged: root.readFamilies()
        onStatusChanged: root.readFamilies()
    }

    // Darwan's themes. Without Darwan the command fails and the row stays hidden.
    property var themes: []
    property bool hasDarwan: false
    Process {
        running: true
        command: ["sh", "-c", "command -v darwan >/dev/null && darwan list"]
        stdout: StdioCollector {
            onStreamFinished: root.themes = Lists.darwanThemes(text)
        }
        onExited: code => root.hasDarwan = code === 0
    }

    Section {
        title: "Appearance"
    }
    ChoiceRow {
        label: "Mode"
        model: Mode.names.map(n => ({ id: n, name: root.pretty(n) }))
        current: Mode.current
        onPicked: id => Mode.set(id)
    }
    ChoiceRow {
        label: "Palette"
        model: [{ id: "wallpaper", name: "Wallpaper" }].concat(root.families.map(f => ({ id: f, name: root.pretty(f) })))
        current: Settings.normalPalette
        onPicked: id => Settings.normalPalette = id
    }
    ChoiceRow {
        label: "Scheme"
        model: [{ id: "dark", name: "Dark" }, { id: "light", name: "Light" }]
        current: Settings.scheme
        onPicked: id => Settings.scheme = id
    }
    ChoiceRow {
        visible: root.hasDarwan
        label: "Lock theme"
        model: [{ id: "", name: "Darwan's own" }].concat(root.themes)
        current: Settings.normalLockTheme
        onPicked: id => Settings.normalLockTheme = id
    }

    Section {
        title: "Motion"
    }
    NumberRow {
        label: "Speed"
        value: Settings.motionSpeed
        from: 0.5
        to: 2
        step: 0.1
        suffix: "×"
        onEdited: v => Settings.motionSpeed = v
    }
    SwitchRow {
        label: "Reduce motion"
        checked: Settings.reduceMotion
        onToggled: on => Settings.reduceMotion = on
    }
}
