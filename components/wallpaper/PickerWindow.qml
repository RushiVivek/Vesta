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

    readonly property var enabledSources: ["folder", "favourites", "wallhaven", "github"]
    // Kept between openings.
    property string source: "folder"
    readonly property var items: source === "favourites" ? WallpaperFolder.favourites : source === "wallhaven" ? Wallhaven.items : source === "github" ? GithubWallpapers.items : WallpaperFolder.items
    property int index: 0
    readonly property var item: items.length > 0 ? items[Math.max(0, Math.min(index, items.length - 1))] : null
    readonly property string profile: WallpaperSettings.s.activeProfile
    // A remote one has no file yet: its fit is kept here until it's set.
    property var remoteFits: ({})
    readonly property string fit: !item ? WallpaperSettings.s.defaultFit
        : item.remote ? (remoteFits[item.path] ?? WallpaperSettings.s.defaultFit) : WallpaperState.fitOf(item.path)
    // The file a remote one became in this profile ("" if it hasn't been
    // downloaded): names aren't unique, so it is looked up by the URL. Only a
    // record inside the profile's folder counts (the folder may have changed).
    readonly property string localPath: {
        const p = item && item.remote ? WallpaperState.remoteFile(profile, item.url) : "";
        return p.startsWith(WallpaperSettings.activeFolder + "/") ? p : "";
    }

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
    // Nothing left to keep or fit: their menus, hidden, close too.
    onItemChanged: {
        if (item === null) {
            keepOpen = false;
            fitOpen = false;
        }
    }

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

    // The fit picked for this item (a remote one's in memory, a file's
    // saved), "" if none was.
    function ownFit(): string {
        if (!item)
            return "";
        if (item.remote)
            return remoteFits[item.path] ?? "";
        const f = WallpaperState.fits[item.path];
        return W.FITS.indexOf(f) >= 0 ? f : "";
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
        else if (localPath !== "" && WallpaperState.isFavourite(p, localPath))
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
        // Wallhaven loads its first page the first time it's looked at, and
        // again if the filters changed (another profile) while away.
        if (id === "wallhaven" && !Wallhaven.started)
            Wallhaven.search("");
        else
            refreshWallhaven();
    }

    // Wallhaven's results are for other filters or another key (settings
    // changed, or another profile): search again, only while it's showing.
    function refreshWallhaven() {
        if (source !== "wallhaven" || !Wallhaven.stale())
            return;
        wanted = "";
        index = 0;
        Wallhaven.search(Wallhaven.query);
    }

    // A switch of profile brings its own filters (closed, a hand edit of the
    // profile waits for the next opening).
    onProfileChanged: {
        if (WallpaperPanel.open && browsing)
            refreshWallhaven();
    }

    // ← or → held down (auto-repeating): the backdrop shows only the small
    // pictures until it's let go.
    property bool holding: false

    // Shift+Enter, with the phone installed: this one becomes the phone's
    // wallpaper (a remote one is downloaded first, as for the desktop).
    readonly property bool hasPhone: Registry.components.indexOf("phone") !== -1
    function setPhone() {
        if (!item || !hasPhone)
            return;
        const done = path => {
            PhonePanel.setWallpaper(path);
            toast.show("Phone wallpaper set", false);
        };
        if (item.remote)
            Wallpaper.fetch(item, done);
        else
            done(item.path);
    }

    // ── profiles and keep ──

    // The profiles the picker lists, steps through and keeps into: hidden
    // ones are reached only by typing the name in search.
    readonly property var shownProfiles: W.visibleProfiles(WallpaperSettings.s.profiles).map(p => p.name)
    // The profiles Keep can copy to: all shown but the active one.
    readonly property var keepTargets: shownProfiles.filter(n => n !== profile)

    // Keep: with one other profile straight there, with more a list opens.
    function keep() {
        if (!item)
            return;
        fitOpen = false;
        profileOpen = false;
        repoOpen = false;
        folderOpen = false;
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
        // The fit picked for it (a file's saved one too) goes with the copy.
        const own = ownFit();
        Wallpaper.keep(item, name, path => rememberFit(path, own));
    }

    // The profile list.
    function profiles() {
        fitOpen = false;
        keepOpen = false;
        repoOpen = false;
        folderOpen = false;
        profileOpen = !profileOpen;
    }

    // Switch profile: remembered, and the folder lists again.
    function pickProfile(name: string) {
        profileOpen = false;
        if (name === profile)
            return;
        const p = WallpaperSettings.s.profiles.find(q => q.name === name);
        const fixed = (p?.fixed ?? false) || (p?.hidden ?? false);
        // A mode or hidden profile is never saved, so a broken file doesn't
        // stop it.
        if (!fixed && (!WallpaperSettings.ready || WallpaperSettings.broken)) {
            toast.show("Can't save: wallpaper.json is " + (WallpaperSettings.broken ? "broken" : "not read yet"), true);
            return;
        }
        wanted = "";
        index = 0;
        WallpaperSettings.pickProfile(name);
    }

    // [ / ]: the previous / next profile, wrapping round. In a hidden one,
    // either goes back to where it was entered from.
    function cycleProfile(step: int) {
        if (WallpaperSettings.hiddenActive) {
            wanted = "";
            index = 0;
            WallpaperSettings.leaveHidden();
            toast.show("Profile: " + profile, false);
            return;
        }
        const names = shownProfiles;
        if (names.length < 2) {
            toast.show("Add another profile in settings to switch", false);
            return;
        }
        const name = W.nextSource(names, profile, step);
        pickProfile(name);
        if (profile === name)
            toast.show("Profile: " + name, false);
    }

    function closeMenus() {
        fitOpen = false;
        keepOpen = false;
        profileOpen = false;
        repoOpen = false;
        folderOpen = false;
    }

    // Search runs on Enter; Wallhaven and GitHub have something to search.
    // On the others (Folder, Favourites) a hidden profile's exact name opens
    // it, leaving nothing behind in the field.
    function runSearch(text: string) {
        const searches = source === "wallhaven" || source === "github";
        const secret = searches ? "" : W.hiddenNamed(WallpaperSettings.s.profiles, text);
        if (secret !== "") {
            topBar.clearSearch();
            takeKeys();
            pickProfile(secret);
            return;
        }
        if (!searches)
            return;
        wanted = "";
        index = 0;
        if (source === "github")
            GithubWallpapers.query = text;
        else
            Wallhaven.search(text);
    }

    // ── GitHub ──

    // True when the chosen repo has no list yet (nothing is asked for on its
    // own; the user presses refresh).
    readonly property bool needsRefresh: source === "github" && GithubWallpapers.repo !== "" && GithubWallpapers.list === null

    function refreshRepo() {
        if (source === "github")
            GithubWallpapers.refresh(GithubWallpapers.repo);
    }

    // The repo list opens when there is a choice to make.
    function repos() {
        if (source !== "github" || GithubWallpapers.entries.length < 2)
            return;
        fitOpen = false;
        keepOpen = false;
        profileOpen = false;
        folderOpen = false;
        repoOpen = !repoOpen;
    }

    function folders() {
        if (source !== "github" || GithubWallpapers.folders.length === 0)
            return;
        fitOpen = false;
        keepOpen = false;
        profileOpen = false;
        repoOpen = false;
        folderOpen = !folderOpen;
    }

    function pickRepo(name: string) {
        repoOpen = false;
        if (name === GithubWallpapers.repo)
            return;
        wanted = "";
        index = 0;
        GithubWallpapers.pickRepo(name);
    }

    function pickFolder(name: string) {
        folderOpen = false;
        // The first entry stands for every folder.
        const f = name === allFolders ? "" : name;
        if (f === GithubWallpapers.shownFolder)
            return;
        wanted = "";
        index = 0;
        GithubWallpapers.folder = f;
    }

    readonly property string allFolders: "All folders"

    // The settings view takes the place of the picker.
    readonly property bool browsing: WallpaperPanel.view === "browse"

    function openSettings() {
        WallpaperPanel.view = "settings";
    }

    function leaveSettings() {
        WallpaperPanel.view = "browse";
    }

    // Back from the search field (or a menu) to the picker's keys.
    function takeKeys() {
        if (browsing)
            keys.forceActiveFocus();
        else
            settingsLoader.item?.take();
    }

    // ── opening ──

    property bool fitOpen: false
    property bool keepOpen: false
    property bool profileOpen: false
    property bool repoOpen: false
    property bool folderOpen: false
    property bool helpOpen: false
    // H: everything but the wallpaper hidden, undimmed, to see it as it would
    // be set. The keys still work; H, Esc or a click brings the rest back.
    property bool uiHidden: false
    readonly property bool chrome: browsing && !uiHidden

    function toggleUi() {
        closeMenus();
        fitOpen = false;
        helpOpen = false;
        uiHidden = !uiHidden;
        takeKeys();
    }

    // Each opening starts on the wallpaper in use when it's in the list,
    // else on the first one.
    Connections {
        target: WallpaperPanel

        function onOpenChanged(): void {
            root.holding = false;
            // A hidden profile is left on closing, so no later opening
            // shows it.
            if (!WallpaperPanel.open) {
                WallpaperSettings.leaveHidden();
                return;
            }
            // The profile (or its filters) may have changed while closed.
            if (root.browsing)
                root.refreshWallhaven();
            root.closeMenus();
            root.helpOpen = false;
            root.uiHidden = false;
            root.index = 0;
            root.wanted = Wallpaper.current;
            root.follow();
            root.takeKeys();
        }
    }

    Connections {
        target: WallpaperPanel

        function onViewChanged(): void {
            root.closeMenus();
            root.helpOpen = false;
            root.uiHidden = false;
            // Filters or the key changed in settings: search again.
            if (root.browsing)
                root.refreshWallhaven();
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

    // A refresh that fails, said once; with nothing listed the empty note
    // says it instead.
    Connections {
        target: GithubWallpapers

        function onFailed(message: string): void {
            if (WallpaperPanel.open && root.browsing && root.source === "github" && root.items.length > 0)
                toast.show(message, true);
        }
    }

    // A later page that fails is said once; with nothing listed the empty
    // note says it instead.
    Connections {
        target: Wallhaven

        function onErrorChanged(): void {
            if (WallpaperPanel.open && root.browsing && root.source === "wallhaven" && Wallhaven.error !== "" && Wallhaven.items.length > 0)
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
        kind: "picker"
        shown: WallpaperPanel.open
        // The cards move as one piece; the backdrop and bars just fade.
        body: stage

        Item {
            id: keys
            anchors.fill: parent
            focus: true

            Keys.onPressed: event => root.key(event)
            // The held arrow let go: the one landed on loads.
            Keys.onReleased: event => {
                if (!event.isAutoRepeat && (event.key === Qt.Key_Left || event.key === Qt.Key_Right))
                    root.holding = false;
            }

            Backdrop {
                id: backdrop
                // Below everything, so a mode can draw between it and the
                // cards (Spider-Man's web net).
                z: -1
                anchors.fill: parent
                // Nothing to show: the wallpaper in use. Closed: nothing, so
                // no full-size picture stays in memory.
                // A Wallhaven or GitHub one: its full picture (in memory only;
                // files are saved only by Set, Keep or a heart), so every Fit
                // looks as it will once set.
                path: !linger.active ? "" : root.item ? (root.item.remote ? root.item.url : root.item.path) : root.source === "wallhaven" || root.source === "github" ? "" : Wallpaper.current
                // Until then, its small picture (the card's) at once.
                lowPath: linger.active && root.item?.remote ? root.item.path : ""
                lowResolution: root.item?.remote ? root.item.resolution : ""
                fit: root.item ? root.fit : "fill"
                dim: root.uiHidden ? 0 : 0.35
                quick: root.uiHidden
                holding: root.holding
                // What the cards load theirs at (Slice.qml / Card.qml).
                lowWidth: WallpaperSettings.s.style === "slices" ? 768 : 512
            }

            // The wheel and clicks on the empty backdrop.
            MouseArea {
                anchors.fill: parent
                property real wheel: 0
                onClicked: {
                    if (root.uiHidden) {
                        root.toggleUi();
                        return;
                    }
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
                visible: root.chrome
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: 24
                profile: root.profile
                profileOpen: root.profileOpen
                source: root.source
                enabledSources: root.enabledSources
                repoName: GithubWallpapers.repo
                repoCount: GithubWallpapers.entries.length
                folderName: GithubWallpapers.shownFolder === "" ? root.allFolders : GithubWallpapers.shownFolder
                hasFolders: GithubWallpapers.folders.length > 0
                repoOpen: root.repoOpen
                folderOpen: root.folderOpen
                refreshing: GithubWallpapers.refreshing !== ""
                onRepoClicked: root.repos()
                onFolderClicked: root.folders()
                onRefreshClicked: root.refreshRepo()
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
                visible: root.chrome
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
                    // Nothing built while closed or switched off: a hidden
                    // ListView still builds its thumbnails, and they'd still
                    // ask for stills and GitHub previews.
                    items: linger.active && stage.strip ? root.items : []
                    current: root.index
                    onPicked: i => root.go(i)
                }

                EmptyNote {
                    anchors.centerIn: parent
                    readonly property bool wh: root.source === "wallhaven"
                    readonly property bool gh: root.source === "github"
                    visible: root.items.length === 0 && (wh || gh || root.source === "favourites" || WallpaperFolder.error !== "")
                    icon: gh ? String.fromCodePoint(GithubWallpapers.error !== "" ? 0xF0976 : 0xF02A4) : String.fromCodePoint(wh ? (Wallhaven.error !== "" ? 0xF0976 : 0xF059F) : root.source === "favourites" ? 0xF02D5 : WallpaperFolder.error === "missing" ? 0xF0256 : 0xF024B)
                    title: gh ? root.githubTitle()
                        : wh ? (Wallhaven.error !== "" ? Wallhaven.error : Wallhaven.loading ? "Loading..." : "Nothing found")
                        : root.source === "favourites" ? "No favourites in this profile yet"
                        : WallpaperFolder.error === "missing" ? "This folder doesn't exist" : "No wallpapers here yet"
                    action: gh && root.githubCanRefresh() ? (GithubWallpapers.error !== "" ? "Try again" : "Refresh") : ""
                    onActed: root.refreshRepo()
                    detail: gh ? root.githubDetail()
                        : wh ? (Wallhaven.error !== "" ? "Folders and favourites still work." : "") : root.source === "favourites" ? "Press F on a wallpaper to add it here." : WallpaperSettings.activeFolder
                }
            }

            // A repo too big for GitHub's listing is shown part-way.
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: topBar.bottom
                anchors.topMargin: 8
                visible: root.chrome && root.source === "github" && GithubWallpapers.truncated
                text: "This repo is too big to list fully"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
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
                visible: root.chrome && root.item !== null
                item: root.item
                resolution: root.item?.remote ? root.item.resolution.replace("x", "×") : backdrop.resolution
                position: root.index + 1
                count: root.items.length
                favourite: root.item !== null && (root.item.remote ? root.localPath !== "" && WallpaperState.isFavourite(root.profile, root.localPath) : WallpaperState.isFavourite(root.profile, root.item.path))
                fit: root.fit
                fitOpen: root.fitOpen
                keepOpen: root.keepOpen
                busy: Wallpaper.busy || Wallpaper.keeping !== null
                onHeartClicked: root.toggleFavourite()
                onFitClicked: {
                    root.keepOpen = false;
                    root.profileOpen = false;
                    root.repoOpen = false;
                    root.folderOpen = false;
                    root.fitOpen = !root.fitOpen;
                }
                onKeepClicked: root.keep()
                onSetClicked: root.setCurrent()
            }

            // Hide everything but the wallpaper (H), beside the keys button.
            PillButton {
                visible: root.chrome
                anchors.right: keysButton.left
                anchors.rightMargin: 8
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 36
                icon: String.fromCodePoint(0xF0209)
                label: "H"
                onClicked: root.toggleUi()
            }

            // The keys, at the bottom right, for anyone who doesn't know ?.
            PillButton {
                id: keysButton
                visible: root.chrome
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
                names: root.shownProfiles
                marked: root.profile
                x: Math.max(16, Math.min(keys.width - width - 16, topBar.x))
                y: topBar.y + topBar.height + 8
                onChosen: name => root.pickProfile(name)
            }

            RepoMenu {
                id: repoMenu
                visible: root.repoOpen && root.source === "github"
                names: GithubWallpapers.entries.map(e => e.repo)
                marked: GithubWallpapers.repo
                x: root.menuX(topBar.repoAnchor, width)
                y: topBar.y + topBar.height + 8
                onChosen: name => root.pickRepo(name)
            }

            FolderMenu {
                id: folderMenu
                visible: root.folderOpen && root.source === "github"
                names: [root.allFolders].concat(GithubWallpapers.folders)
                marked: GithubWallpapers.shownFolder === "" ? root.allFolders : GithubWallpapers.shownFolder
                x: root.menuX(topBar.folderAnchor, width)
                y: topBar.y + topBar.height + 8
                onChosen: name => root.pickFolder(name)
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

            // The settings, in place of the picker; built only while shown.
            Loader {
                id: settingsLoader
                anchors.fill: parent
                active: !root.browsing

                sourceComponent: SettingsView {
                    onBack: root.leaveSettings()
                }
            }

            // The keys over a darker picker; a click anywhere hides them.
            ModeFrame {
                role: "scrim"
                radius: 0
                borderWidth: 0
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

    // Where a menu opens: centred under its button, kept on screen.
    function menuX(anchor: Item, w: real): real {
        // Named so the binding follows the bar's layout.
        topBar.x + topBar.width;
        const p = anchor.mapToItem(keys, anchor.width / 2, 0);
        return Math.max(16, Math.min(keys.width - w - 16, p.x - w / 2));
    }

    // What the empty note says for GitHub.
    function githubTitle(): string {
        const g = GithubWallpapers;
        if (g.entries.length === 0)
            return "No GitHub repos yet";
        if (g.refreshing !== "")
            return "Listing " + g.repo + "...";
        if (g.error !== "")
            return g.error;
        if (g.list === null)
            return "Refresh to list this repo";
        return g.query.trim() !== "" ? "Nothing found" : "No wallpapers in this folder";
    }

    function githubDetail(): string {
        const g = GithubWallpapers;
        if (g.entries.length === 0)
            return "Add owner/repo to githubRepos in wallpaper.json.";
        if (g.list === null && g.refreshing === "" && g.error === "")
            return g.repo + "  ·  one request to GitHub, then it's kept";
        return "";
    }

    function githubCanRefresh(): bool {
        return GithubWallpapers.repo !== "" && GithubWallpapers.refreshing === "" && GithubWallpapers.list === null;
    }

    // ── keys ──

    function key(event: var) {
        // Typing in the search field is the field's (it handles Esc itself).
        if (topBar.searching)
            return;
        // The settings view: Esc leaves a text field, else goes back; every
        // other key is the focused field's (Tab moves on) and never the
        // picker's.
        if (!browsing) {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                settingsLoader.item?.esc();
            }
            return;
        }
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
        // (Keep's list only while there is a wallpaper to keep, as it shows.)
        const menu = profileOpen ? profileMenu : keepOpen && item !== null ? keepMenu : repoOpen ? repoMenu : folderOpen ? folderMenu : null;
        if (menu) {
            if (k === Qt.Key_Escape)
                closeMenus();
            else if (k === Qt.Key_Up || k === Qt.Key_Down)
                menu.step(k === Qt.Key_Up ? -1 : 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                menu.accept();
            return;
        }
        // Keys that open something on screen bring the rest back, then act.
        if (uiHidden && [Qt.Key_Question, Qt.Key_Slash, Qt.Key_K, Qt.Key_P, Qt.Key_G, Qt.Key_C].indexOf(k) >= 0)
            uiHidden = false;
        if (k === Qt.Key_Escape) {
            if (uiHidden)
                toggleUi();
            else if (fitOpen)
                fitOpen = false;
            else
                WallpaperPanel.close();
        } else if (k === Qt.Key_H) {
            toggleUi();
        } else if (k === Qt.Key_Question) {
            helpOpen = !helpOpen;
        } else if (fitOpen && (k === Qt.Key_Up || k === Qt.Key_Down)) {
            fitMenu.step(k === Qt.Key_Up ? -1 : 1);
        } else if (fitOpen && (k === Qt.Key_Return || k === Qt.Key_Enter)) {
            fitOpen = false;
        } else if (k === Qt.Key_Left || k === Qt.Key_Right) {
            // Set before the move, so the backdrop knows not to load.
            holding = event.isAutoRepeat;
            move(k === Qt.Key_Left ? -1 : 1);
        } else if (k === Qt.Key_Home) {
            go(0);
        } else if (k === Qt.Key_End) {
            go(items.length - 1);
        } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && (event.modifiers & Qt.ShiftModifier) && hasPhone) {
            setPhone();
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (needsRefresh)
                refreshRepo();
            else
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
        } else if (k === Qt.Key_BracketRight || k === Qt.Key_BracketLeft) {
            cycleProfile(k === Qt.Key_BracketRight ? 1 : -1);
        } else if (k === Qt.Key_G) {
            repos();
        } else if (k === Qt.Key_C) {
            folders();
        } else if (k === Qt.Key_F5) {
            refreshRepo();
        } else {
            event.accepted = false;
        }
    }
}
