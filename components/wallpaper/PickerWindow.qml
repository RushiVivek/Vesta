import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/wallpaper.js" as W

// The wallpaper picker: over the whole focused screen, the middle wallpaper
// previewed full-screen behind (Backdrop), the source tabs on top, the cards
// in the middle and what to do with the middle one at the bottom. It holds
// the keyboard while open, so the letter keys always reach it.
PanelWindow {
    id: root

    // ── what's shown ──

    // Folder, Favourites and Wallhaven for now; GitHub joins later.
    readonly property var enabledSources: ["folder", "favourites", "wallhaven"]
    // Kept between openings.
    property string source: "folder"
    readonly property var items: source === "favourites" ? WallpaperFolder.favourites : source === "wallhaven" ? Wallhaven.items : WallpaperFolder.items
    property int index: 0
    readonly property var item: items.length > 0 ? items[Math.max(0, Math.min(index, items.length - 1))] : null
    readonly property string profile: WallpaperSettings.s.activeProfile
    // A remote one has no file yet: its fit is kept here until it's set.
    property var remoteFits: ({})
    readonly property string fit: !item ? WallpaperSettings.s.defaultFit
        : item.remote ? (remoteFits[item.path] ?? WallpaperSettings.s.defaultFit) : WallpaperState.fitOf(item.path)
    // Where a remote one lands once downloaded: the active folder, by its name.
    readonly property string localPath: item && item.remote ? WallpaperSettings.activeFolder + "/" + item.name : ""

    // The wallpaper the picker means to be on, kept when the list changes
    // under it (a re-list, a sort, an unfavourite) and when it's still empty.
    // Only a move by the user changes it, so the re-list that arrives after
    // opening still lands on the wallpaper in use.
    property string wanted: ""

    // Back on the wanted one if it's there, else as near as possible.
    function follow() {
        if (items.length === 0)
            return;
        const i = items.findIndex(it => it.path === wanted);
        index = i >= 0 ? i : Math.max(0, Math.min(index, items.length - 1));
    }

    onItemsChanged: {
        follow();
        loadMore();
    }
    onIndexChanged: loadMore()

    // Near the end of Wallhaven's results: the next page.
    function loadMore() {
        if (source === "wallhaven" && items.length > 0 && index >= items.length - 5)
            Wallhaven.more();
    }

    function go(i: int) {
        if (items.length === 0)
            return;
        index = Math.max(0, Math.min(i, items.length - 1));
        wanted = items[index].path;
    }

    function move(step: int) {
        go(index + step);
    }

    // A random one other than this one.
    function jumpRandom() {
        if (items.length < 2)
            return;
        const r = Math.floor(Math.random() * (items.length - 1));
        go(r >= index ? r + 1 : r);
    }

    function setCurrent() {
        if (!item || Wallpaper.busy || Wallpaper.keeping)
            return;
        const f = fit;
        const own = ownFit();
        if (item.remote)
            Wallpaper.fetch(item, path => {
                rememberFit(path, own);
                Wallpaper.set(path, f);
            });
        else
            Wallpaper.set(item.path, f);
    }

    // The fit picked for a remote item, "" if none was.
    function ownFit(): string {
        return item && item.remote ? (remoteFits[item.path] ?? "") : "";
    }

    // The picked fit goes with the downloaded file.
    function rememberFit(path: string, f: string) {
        if (f !== "")
            WallpaperState.setFit(path, f);
    }

    function toggleFavourite() {
        if (!item)
            return;
        const p = profile;
        const own = ownFit();
        if (!item.remote)
            WallpaperState.toggleFavourite(p, item.path);
        else if (WallpaperState.isFavourite(p, localPath))
            WallpaperState.toggleFavourite(p, localPath);
        else if (!Wallpaper.keeping)
            Wallpaper.fetch(item, path => {
                rememberFit(path, own);
                if (!WallpaperState.isFavourite(p, path))
                    WallpaperState.toggleFavourite(p, path);
            });
    }

    function setFit(f: string) {
        if (!item)
            return;
        if (item.remote) {
            const next = Object.assign({}, remoteFits);
            next[item.path] = f;
            remoteFits = next;
        } else {
            WallpaperState.setFit(item.path, f);
        }
    }

    function nextSource(step: int) {
        pickSource(W.nextSource(enabledSources, source, step));
    }

    function pickSource(id: string) {
        if (enabledSources.indexOf(id) < 0 || id === source)
            return;
        closeMenus();
        // On the same wallpaper if the new source has it, else its first.
        if (item)
            wanted = item.path;
        index = 0;
        source = id;
        // Wallhaven loads its first page the first time it's looked at.
        if (id === "wallhaven" && !Wallhaven.started)
            Wallhaven.search("");
    }

    // ── profiles and keep ──

    // The profiles Keep can copy to: all but the active one.
    readonly property var keepTargets: WallpaperSettings.s.profiles.map(p => p.name).filter(n => n !== profile)

    // Keep: with one other profile straight there, with more a list opens.
    function keep() {
        if (!item)
            return;
        fitOpen = false;
        profileOpen = false;
        if (keepTargets.length === 0) {
            keepOpen = false;
            toast.show("Add another profile in settings to keep wallpapers there", false);
        } else if (keepTargets.length === 1) {
            keepOpen = false;
            keepIn(keepTargets[0]);
        } else {
            keepOpen = !keepOpen;
        }
    }

    function keepIn(name: string) {
        keepOpen = false;
        if (!item)
            return;
        const own = ownFit();
        Wallpaper.keep(item, name, path => rememberFit(path, own));
    }

    // The profile list.
    function profiles() {
        fitOpen = false;
        keepOpen = false;
        profileOpen = !profileOpen;
    }

    // Switch profile: remembered, and the folder lists again.
    function pickProfile(name: string) {
        profileOpen = false;
        if (name === profile)
            return;
        if (!WallpaperSettings.ready || WallpaperSettings.broken) {
            toast.show("Can't save: wallpaper.json is " + (WallpaperSettings.broken ? "broken" : "not read yet"), true);
            return;
        }
        wanted = "";
        index = 0;
        WallpaperSettings.set("activeProfile", name);
    }

    function closeMenus() {
        fitOpen = false;
        keepOpen = false;
        profileOpen = false;
    }

    // Search runs on Enter; only Wallhaven has anything to search.
    function runSearch(text: string) {
        if (source !== "wallhaven")
            return;
        wanted = "";
        index = 0;
        Wallhaven.search(text);
    }

    // The settings view. Arrives in Task 10.
    function openSettings() {
    }

    // Back from the search field (or a menu) to the picker's keys.
    function takeKeys() {
        keys.forceActiveFocus();
    }

    // ── opening ──

    property bool fitOpen: false
    property bool keepOpen: false
    property bool profileOpen: false
    property bool helpOpen: false

    // Each opening starts on the wallpaper in use when it's in the list,
    // else on the first one.
    Connections {
        target: WallpaperPanel

        function onOpenChanged(): void {
            if (!WallpaperPanel.open)
                return;
            root.closeMenus();
            root.helpOpen = false;
            root.index = 0;
            root.wanted = Wallpaper.current;
            root.follow();
            root.takeKeys();
        }
    }

    Connections {
        target: Wallpaper

        function onFailed(message: string): void {
            if (WallpaperPanel.open)
                toast.show(message, true);
        }

        function onKept(name: string, profile: string): void {
            if (WallpaperPanel.open)
                toast.show("Kept " + name + " in " + profile, false);
        }

        function onDone(path: string): void {
            // With closeOnSet the picker is closing anyway.
            if (WallpaperPanel.open && !WallpaperSettings.s.closeOnSet)
                toast.show("Set " + path.slice(path.lastIndexOf("/") + 1), false);
        }
    }

    // A later page that fails is said once; with nothing listed the empty
    // note says it instead.
    Connections {
        target: Wallhaven

        function onErrorChanged(): void {
            if (WallpaperPanel.open && root.source === "wallhaven" && Wallhaven.error !== "" && Wallhaven.items.length > 0)
                toast.show(Wallhaven.error, true);
        }
    }

    // ── the window ──

    // The focused monitor, followed only while closed: open, it stays put.
    Binding on screen {
        value: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
        when: !linger.active
        restoreMode: Binding.RestoreNone
    }
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vesta-wallpaper"
    WlrLayershell.keyboardFocus: WallpaperPanel.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: WallpaperPanel.open
    }

    ModeSurface {
        anchors.fill: parent
        kind: "panel"
        shown: WallpaperPanel.open

        Item {
            id: keys
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => root.key(event)

            Backdrop {
                id: backdrop
                anchors.fill: parent
                // Nothing to show: the wallpaper in use. Closed: nothing, so
                // no full-size picture stays in memory.
                path: !linger.active ? "" : root.item ? root.item.path : root.source === "wallhaven" ? "" : Wallpaper.current
                fit: root.item ? root.fit : "fill"
            }

            // The wheel and clicks on the empty backdrop.
            MouseArea {
                anchors.fill: parent
                property real wheel: 0
                onClicked: {
                    root.closeMenus();
                    root.helpOpen = false;
                    root.takeKeys();
                }
                // A touchpad sends many small steps: one move per notch's worth.
                onWheel: event => {
                    wheel += event.angleDelta.y !== 0 ? event.angleDelta.y : -event.angleDelta.x;
                    while (Math.abs(wheel) >= 120) {
                        root.move(wheel > 0 ? -1 : 1);
                        wheel -= wheel > 0 ? 120 : -120;
                    }
                }
            }

            TopBar {
                id: topBar
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 24
                profile: root.profile
                profileOpen: root.profileOpen
                source: root.source
                enabledSources: root.enabledSources
                onProfileClicked: root.profiles()
                onSourcePicked: id => root.pickSource(id)
                onSearchRun: text => root.runSearch(text)
                onSearchLeft: root.takeKeys()
                onGearClicked: root.openSettings()
            }

            // Between the bars, the cards as big as fits: at most 40 % of the
            // width so two neighbours show on each side.
            Item {
                id: stage
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: topBar.bottom
                anchors.bottom: bottomBar.top
                readonly property real aspect: root.width / Math.max(1, root.height)
                readonly property real cardW: Math.min(width * 0.4, (height - 80) * aspect)

                readonly property bool strip: WallpaperSettings.s.miniStrip && root.items.length > 0

                Carousel {
                    anchors.fill: parent
                    // Lifted 20 px to make room for the mini strip.
                    anchors.bottomMargin: stage.strip ? 40 : 0
                    visible: root.items.length > 0
                    // No cards at all while closed.
                    active: linger.active
                    items: root.items
                    current: root.index
                    style: WallpaperSettings.s.style
                    cardW: stage.cardW
                    cardH: stage.cardW / stage.aspect
                    onPicked: i => {
                        if (i === root.index)
                            root.setCurrent();
                        else
                            root.go(i);
                    }
                }

                MiniStrip {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    visible: stage.strip
                    // Nothing built while closed.
                    items: linger.active ? root.items : []
                    current: root.index
                    onPicked: i => root.go(i)
                }

                EmptyNote {
                    anchors.centerIn: parent
                    readonly property bool wh: root.source === "wallhaven"
                    visible: root.items.length === 0 && (wh || root.source === "favourites" || WallpaperFolder.error !== "")
                    icon: String.fromCodePoint(wh ? (Wallhaven.error !== "" ? 0xF0976 : 0xF059F) : root.source === "favourites" ? 0xF02D5 : WallpaperFolder.error === "missing" ? 0xF0256 : 0xF024B)
                    title: wh ? (Wallhaven.error !== "" ? Wallhaven.error : Wallhaven.loading ? "Loading..." : "Nothing found")
                        : root.source === "favourites" ? "No favourites in this profile yet"
                        : WallpaperFolder.error === "missing" ? "This folder doesn't exist" : "No wallpapers here yet"
                    detail: wh ? (Wallhaven.error !== "" ? "Folders and favourites still work." : "") : root.source === "favourites" ? "Press F on a wallpaper to add it here." : WallpaperSettings.activeFolder
                }
            }

            Toast {
                id: toast
                // Over an open Fit menu too.
                z: 1
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: bottomBar.top
                anchors.bottomMargin: 16
            }

            BottomBar {
                id: bottomBar
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                // Nothing to act on: no bar of greyed-out buttons.
                visible: root.item !== null
                item: root.item
                resolution: root.item?.remote ? root.item.resolution.replace("x", "×") : backdrop.resolution
                position: root.index + 1
                count: root.items.length
                favourite: root.item !== null && WallpaperState.isFavourite(root.profile, root.item.remote ? root.localPath : root.item.path)
                fit: root.fit
                fitOpen: root.fitOpen
                keepOpen: root.keepOpen
                busy: Wallpaper.busy || Wallpaper.keeping !== null
                onHeartClicked: root.toggleFavourite()
                onFitClicked: {
                    root.keepOpen = false;
                    root.profileOpen = false;
                    root.fitOpen = !root.fitOpen;
                }
                onKeepClicked: root.keep()
                onSetClicked: root.setCurrent()
            }

            // The keys, at the bottom right, for anyone who doesn't know ?.
            PillButton {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 28
                anchors.bottomMargin: 36
                icon: String.fromCodePoint(0xF030C)
                label: "?"
                active: root.helpOpen
                onClicked: root.helpOpen = !root.helpOpen
            }

            FitMenu {
                id: fitMenu
                visible: root.fitOpen && root.item !== null
                fit: root.fit
                // Above the Fit button.
                x: {
                    const b = bottomBar.fitAnchor;
                    // Named so the binding follows the bar's layout.
                    bottomBar.x + bottomBar.width + b.x + b.width;
                    const p = b.mapToItem(keys, b.width / 2, 0);
                    return Math.max(16, Math.min(keys.width - width - 16, p.x - width / 2));
                }
                y: bottomBar.y - height - 10
                onChosen: f => root.setFit(f)
            }

            ProfileMenu {
                id: profileMenu
                visible: root.profileOpen
                names: WallpaperSettings.s.profiles.map(q => q.name)
                marked: root.profile
                x: Math.max(16, Math.min(keys.width - width - 16, topBar.x))
                y: topBar.y + topBar.height + 8
                onChosen: name => root.pickProfile(name)
            }

            KeepMenu {
                id: keepMenu
                visible: root.keepOpen && root.item !== null
                names: root.keepTargets
                x: {
                    const b = bottomBar.keepAnchor;
                    bottomBar.x + bottomBar.width + b.x + b.width;
                    const p = b.mapToItem(keys, b.width / 2, 0);
                    return Math.max(16, Math.min(keys.width - width - 16, p.x - width / 2));
                }
                y: bottomBar.y - height - 10
                onChosen: name => root.keepIn(name)
            }

            // The keys over a darker picker; a click anywhere hides them.
            Rectangle {
                anchors.fill: parent
                visible: root.helpOpen
                color: Qt.rgba(0, 0, 0, 0.5)

                MouseArea {
                    anchors.fill: parent
                    onClicked: root.helpOpen = false
                }

                KeysHelp {
                    anchors.centerIn: parent
                    onDismissed: root.helpOpen = false
                }
            }
        }
    }

    // ── keys ──

    function key(event: var) {
        // Typing in the search field is the field's (it handles Esc itself).
        if (topBar.searching)
            return;
        // Shortcuts of other programs, never the picker's.
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        event.accepted = true;
        const k = event.key;
        // The keys list is only read: any key puts it away, nothing else.
        if (helpOpen) {
            helpOpen = false;
            return;
        }
        // An open list takes the keys: arrows and Enter are its, Esc puts it
        // away, the rest (letters included) does nothing.
        const menu = profileOpen ? profileMenu : keepOpen ? keepMenu : null;
        if (menu) {
            if (k === Qt.Key_Escape)
                closeMenus();
            else if (k === Qt.Key_Up || k === Qt.Key_Down)
                menu.step(k === Qt.Key_Up ? -1 : 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                menu.accept();
            return;
        }
        if (k === Qt.Key_Escape) {
            if (fitOpen)
                fitOpen = false;
            else
                WallpaperPanel.close();
        } else if (k === Qt.Key_Question) {
            helpOpen = !helpOpen;
        } else if (fitOpen && (k === Qt.Key_Up || k === Qt.Key_Down)) {
            fitMenu.step(k === Qt.Key_Up ? -1 : 1);
        } else if (fitOpen && (k === Qt.Key_Return || k === Qt.Key_Enter)) {
            fitOpen = false;
        } else if (k === Qt.Key_Left) {
            move(-1);
        } else if (k === Qt.Key_Right) {
            move(1);
        } else if (k === Qt.Key_Home) {
            go(0);
        } else if (k === Qt.Key_End) {
            go(items.length - 1);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            setCurrent();
        } else if (k === Qt.Key_Tab) {
            nextSource(1);
        } else if (k === Qt.Key_Backtab) {
            nextSource(-1);
        } else if (k === Qt.Key_Slash) {
            fitOpen = false;
            helpOpen = false;
            topBar.focusSearch();
        } else if (k === Qt.Key_F) {
            toggleFavourite();
        } else if (k === Qt.Key_R) {
            jumpRandom();
        } else if (k === Qt.Key_K) {
            keep();
        } else if (k === Qt.Key_P) {
            profiles();
        } else {
            event.accepted = false;
        }
    }
}
