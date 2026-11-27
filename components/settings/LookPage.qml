import QtQuick
import Qt.labs.folderlistmodel
import Quickshell.Io
import qs.core
import qs.services
import "../../services/lib/lists.js" as Lists
import "../../services/lib/modelook.js" as ML
import "../../core/lib/windowframe.js" as WF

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

    // The cursor theme for the current mode, from the themes installed
    // (looked up again each time the page is shown).
    property var cursorThemes: []
    Process {
        id: cursorScan
        running: true
        command: ["sh", "-c", 'find -L "${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/local/share/icons /usr/share/icons -mindepth 2 -maxdepth 2 \\( -name cursors -o -name manifest.hl \\) 2>/dev/null; true']
        stdout: StdioCollector {
            onStreamFinished: root.cursorThemes = ML.cursorThemes(text)
        }
    }
    ChoiceRow {
        label: "Cursor in " + (Mode.def?.displayName ?? "this mode")
        searchable: true
        model: [{ id: "", name: root.normal ? "Your own" : (Mode.def?.displayName ?? "The mode") + "'s own" }].concat(root.cursorThemes.map(t => ({ id: t, name: t })))
        current: ModeLook.chosenCursor
        onPicked: id => ModeLook.chooseCursor(id)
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

    // The frame around application windows, for a mode that has them
    // (ModeDef.windowFrames; drawn by the imgborders Hyprland plugin).
    readonly property var windowFrames: Mode.def?.windowFrames ?? []
    ChoiceRow {
        visible: root.windowFrames.length > 0
        label: "Window frame"
        model: root.windowFrames.map(f => ({ id: f.id, name: f.name })).concat([{ id: "none", name: "None" }])
        current: WF.choiceId(root.windowFrames, Settings.modeFrames?.[Mode.current])
        onPicked: id => {
            const next = Object.assign({}, Settings.modeFrames || {});
            next[Mode.current] = id;
            Settings.modeFrames = next;
        }
    }

    // The mode's sprite figures (ModeDef.figures), as built into the data
    // folder. Shown only when there's something to pick.
    // Figures built since the page was last shown.
    onVisibleChanged: if (visible) {
        Figures.refresh();
        cursorScan.running = true;
    }
    readonly property var figureIndex: Figures.index
    readonly property var figurePick: Figures.pick
    readonly property var pickedPack: figurePick ? (figureIndex?.packs ?? []).find(p => p.id === figurePick.pack) ?? null : null

    Section {
        visible: root.figurePick !== null
        title: "Figure"
    }
    ChoiceRow {
        visible: root.figurePick !== null
        label: "Set"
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
    // How often he shows up when a panel opens (0 never, 100 every time).
    NumberRow {
        visible: root.figurePick !== null
        label: "Shows up on panels"
        value: Math.round(100 * (isNaN(Number(Settings.figureChance)) ? 1 : Math.max(0, Math.min(1, Number(Settings.figureChance)))))
        from: 0
        to: 100
        step: 10
        suffix: " %"
        onEdited: v => Settings.figureChance = v / 100
    }
    // How often he drops in for a visit (components/visitor), per minute.
    // Separate from panels. A set without hanging frames (Luka) can't visit.
    NumberRow {
        readonly property bool canHang: (Figures.meta?.roles?.hang?.length ?? 0) > 0
        visible: root.figurePick !== null && !!Mode.resolved("visitor") && Registry.components.includes("visitor")
        enabled: canHang
        label: canHang ? "Visits (per minute)" : "Visits (this set can't hang)"
        value: {
            const c = Number(Settings.visitChance);
            return Math.round(100 * (isNaN(c) ? 0.1 : Math.max(0, Math.min(0.5, c))));
        }
        from: 0
        to: 50
        step: 5
        suffix: " %"
        onEdited: v => Settings.visitChance = v / 100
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

    // The mode's sounds (ModeDef.sounds), for modes that have any.
    readonly property bool hasSounds: Object.keys(Mode.resolved("sounds") ?? {}).length > 0
    Section {
        visible: root.hasSounds
        title: "Sounds"
    }
    SwitchRow {
        visible: root.hasSounds
        label: "Mode sounds"
        checked: Settings.modeSounds
        onToggled: on => Settings.modeSounds = on
    }
    NumberRow {
        visible: root.hasSounds
        enabled: Settings.modeSounds
        label: "Volume"
        value: {
            const v = Number(Settings.modeSoundVolume);
            return Math.round(100 * (isNaN(v) ? 0.5 : Math.max(0, Math.min(1, v))));
        }
        from: 0
        to: 100
        step: 10
        suffix: " %"
        onEdited: v => Settings.modeSoundVolume = v / 100
    }
}
