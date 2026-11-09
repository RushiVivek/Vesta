import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.core
import qs.services
import "../../services/lib/lists.js" as Lists
import "../../core/lib/sprites.js" as Sp

// Look: the mode, Normal's palette, scheme and lock theme (shown only in
// Normal: other modes bring their own), and the cursor size.
Page {
    id: root

    title: "Look"

    readonly property bool normal: Mode.current === "normal"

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
        model: Mode.names.map(n => ({ id: n, name: Mode.defs[n]?.displayName || root.pretty(n) }))
        current: Mode.current
        onPicked: id => Mode.set(id)
    }
    ChoiceRow {
        visible: root.normal
        label: "Palette"
        model: [{ id: "wallpaper", name: "Wallpaper" }].concat(root.families.map(f => ({ id: f, name: root.pretty(f) })))
        current: Settings.normalPalette
        onPicked: id => Settings.normalPalette = id
    }
    ChoiceRow {
        visible: root.normal
        label: "Scheme"
        model: [{ id: "dark", name: "Dark" }, { id: "light", name: "Light" }]
        current: Settings.scheme
        onPicked: id => Settings.scheme = id
    }
    ChoiceRow {
        visible: root.hasDarwan && root.normal
        label: "Lock theme"
        model: [{ id: "", name: "Darwan's own" }].concat(root.themes)
        current: Settings.normalLockTheme
        onPicked: id => Settings.normalLockTheme = id
    }

    // Starts at the size Hyprland's config gives; back at that size, the
    // setting is cleared so a later config change is followed again.
    NumberRow {
        label: "Cursor size"
        value: ModeLook.cursorSize
        from: 16
        to: 96
        step: 4
        suffix: " px"
        onEdited: v => Settings.cursorSize = v === ModeLook.defaultCursorSize ? 0 : v
    }

    // The mode's switch animation figures (ModeDef.workspaceSwitch.figures),
    // as built into the data folder. Shown only when there's something to pick.
    readonly property string figures: WorkspaceLead.spec?.figures ?? ""
    property var figureIndex: null
    FileView {
        path: root.figures !== "" ? Paths.dataDir + "/" + root.figures + "/index.json" : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.figureIndex = JSON.parse(text());
            } catch (e) {
                root.figureIndex = null;
            }
        }
        onLoadFailed: root.figureIndex = null
    }
    readonly property var figurePick: Sp.pickFigure(figureIndex, Settings.switchFigure, Settings.switchSkin)
    readonly property var pickedPack: figurePick ? figureIndex.packs.find(p => p.id === figurePick.pack) : null

    Section {
        visible: root.figurePick !== null
        title: "Switch animation"
    }
    ChoiceRow {
        visible: root.figurePick !== null
        label: "Figure"
        model: (root.figureIndex?.packs ?? []).map(p => ({ id: p.id, name: p.name }))
        current: root.figurePick?.pack ?? ""
        onPicked: id => Settings.switchFigure = id
    }
    ChoiceRow {
        visible: root.figurePick !== null && (root.pickedPack?.skins.length ?? 0) > 1
        label: "Skin"
        model: (root.pickedPack?.skins ?? []).map(k => ({ id: k.id, name: k.name }))
        current: root.figurePick?.skin ?? ""
        onPicked: id => Settings.switchSkin = id
    }
    ChoiceRow {
        visible: root.figurePick !== null
        label: "Size"
        model: [{ id: "1", name: "1×" }, { id: "1.5", name: "1.5×" }, { id: "2", name: "2×" }]
        current: String(Settings.switchSize)
        onPicked: id => Settings.switchSize = parseFloat(id)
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
