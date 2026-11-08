import QtQuick
import qs.core
import qs.services

// The picker's options, over the dimmed backdrop in place of the carousel:
// one scrolling column of sections. Every change goes through save(), which
// writes the whole cleaned file or says why it couldn't.
Item {
    id: root

    readonly property var s: WallpaperSettings.s
    readonly property bool hasKey: s.wallhavenApiKey !== ""

    // Back to browsing (the window shows the picker again).
    signal back

    // The keys come here (not to a field) when the view opens.
    function take() {
        card.forceActiveFocus();
    }

    Component.onCompleted: take()

    // Anything being typed is committed first.
    function leave() {
        card.forceActiveFocus();
        back();
    }

    // Esc: in a text field it only leaves the field (which has already put
    // back the saved text); otherwise back to browsing.
    function esc() {
        if (root.Window.window?.activeFocusItem?.settingsField === true)
            take();
        else
            leave();
    }

    function say(message: string) {
        toast.show(message, true);
    }

    // Write one key; false (and a message) when it was refused.
    function save(key: string, value: var): bool {
        const change = ({});
        change[key] = value;
        return saveMany(change);
    }

    function saveMany(change: var): bool {
        const why = WallpaperSettings.refusal();
        if (why !== "") {
            say(why);
            return false;
        }
        WallpaperSettings.setMany(change);
        return true;
    }

    // One Wallhaven filter changed.
    function filter(key: string, value: string) {
        const next = Object.assign({}, s.wallhaven);
        next[key] = value;
        save("wallhaven", next);
    }

    // Text for a filter that must look a certain way, else a message.
    function filterText(key: string, text: string, pattern: var, hint: string) {
        if (text !== "" && !pattern.test(text))
            say(hint);
        else
            filter(key, text);
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)

        // A click outside the card goes back; the wheel isn't the carousel's.
        MouseArea {
            anchors.fill: parent
            onClicked: root.leave()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(760, parent.width - 48)
        height: Math.min(parent.height - 80, 760)
        radius: Theme.radius
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.96)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

        // Clicking the empty card drops the focus out of a field (saving it).
        MouseArea {
            anchors.fill: parent
            onPressed: card.forceActiveFocus()
        }

        Row {
            id: head
            x: 20
            y: 14
            width: parent.width - 40
            height: 36
            spacing: 10

            PillButton {
                activeFocusOnTab: true
                anchors.verticalCenter: parent.verticalCenter
                icon: String.fromCodePoint(0xF004D)
                label: "Back"
                onClicked: root.leave()
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Wallpaper settings"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }
        }

        Flickable {
            id: flick
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: head.bottom
            anchors.topMargin: 8
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 12
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            contentHeight: column.height + 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            // Tab to something out of view scrolls it in.
            Connections {
                target: root.Window.window

                function onActiveFocusItemChanged(): void {
                    const f = root.Window.window.activeFocusItem;
                    if (!f || !column.contains(column.mapFromItem(f, 0, 0)))
                        return;
                    const y = column.mapFromItem(f, 0, 0).y;
                    if (y < flick.contentY)
                        flick.contentY = Math.max(0, y - 8);
                    else if (y + f.height > flick.contentY + flick.height)
                        flick.contentY = Math.min(flick.contentHeight - flick.height, y + f.height - flick.height + 8);
                }
            }

            Column {
                id: column
                width: parent.width - 4
                spacing: 8

                OptSection {
                    width: parent.width
                    group: true
                    // A mode profile shares the look of your own active
                    // profile, so that's the one these settings change.
                    title: "This profile — " + root.s.realActive
                    note: "Each profile keeps its own look, Wallhaven filters and GitHub repos. A new profile starts with a copy of these."
                }

                OptSection {
                    width: parent.width
                    title: "Look"
                }

                OptChoice {
                    width: parent.width
                    label: "Style"
                    model: [{ id: "flat", name: "Flat" }, { id: "cover", name: "Cover" }, { id: "arc", name: "Arc" }, { id: "deck", name: "Deck" }, { id: "slices", name: "Slices" }]
                    current: root.s.style
                    onPicked: id => root.save("style", id)
                }

                OptSwitch {
                    label: "Mini strip"
                    checked: root.s.miniStrip
                    onToggled: on => root.save("miniStrip", on)
                }

                OptChoice {
                    width: parent.width
                    label: "Sort"
                    model: [{ id: "name", name: "Name" }, { id: "newest", name: "Newest" }, { id: "colour", name: "Colour" }]
                    current: root.s.sort
                    onPicked: id => root.save("sort", id)
                }

                OptChoice {
                    width: parent.width
                    label: "Default fit"
                    model: [{ id: "fill", name: "Fill" }, { id: "fit", name: "Fit" }, { id: "stretch", name: "Stretch" }, { id: "center", name: "Center" }]
                    current: root.s.defaultFit
                    onPicked: id => root.save("defaultFit", id)
                }

                OptSection {
                    width: parent.width
                    title: "Wallhaven filters"
                    note: "Sketchy and NSFW need the API key (under All profiles). Changes apply when you leave settings."
                }

                OptFlags {
                    label: "Categories"
                    model: [{ name: "General" }, { name: "Anime" }, { name: "People" }]
                    bits: root.s.wallhaven.categories
                    onChanged: bits => root.filter("categories", bits)
                }

                OptFlags {
                    label: "Purity"
                    model: [{ name: "SFW" }, { name: "Sketchy", locked: !root.hasKey }, { name: "NSFW", locked: !root.hasKey }]
                    bits: root.s.wallhaven.purity
                    onChanged: bits => root.filter("purity", bits)
                }

                OptChoice {
                    width: parent.width
                    label: "Sorting"
                    model: [{ id: "toplist", name: "Top" }, { id: "date_added", name: "Latest" }, { id: "relevance", name: "Relevance" }, { id: "random", name: "Random" }, { id: "views", name: "Views" }, { id: "favorites", name: "Favourites" }, { id: "hot", name: "Hot" }]
                    current: root.s.wallhaven.sorting
                    onPicked: id => root.filter("sorting", id)
                }

                OptChoice {
                    visible: root.s.wallhaven.sorting === "toplist"
                    width: parent.width
                    label: "Top of"
                    model: [{ id: "1d", name: "Day" }, { id: "3d", name: "3 days" }, { id: "1w", name: "Week" }, { id: "1M", name: "Month" }, { id: "3M", name: "3 months" }, { id: "6M", name: "6 months" }, { id: "1y", name: "Year" }]
                    current: root.s.wallhaven.topRange
                    onPicked: id => root.filter("topRange", id)
                }

                OptField {
                    width: parent.width
                    label: "Ratios"
                    value: root.s.wallhaven.ratios
                    placeholder: "16x9,16x10 (any if empty)"
                    onCommitted: text => root.filterText("ratios", text, /^\d+x\d+(,\d+x\d+)*$/, "Ratios look like 16x9 or 16x9,16x10")
                }

                OptField {
                    width: parent.width
                    label: "Minimum resolution"
                    value: root.s.wallhaven.atleast
                    placeholder: "1920x1080 (any if empty)"
                    onCommitted: text => root.filterText("atleast", text, /^\d+x\d+$/, "A resolution looks like 1920x1080")
                }

                OptSection {
                    width: parent.width
                    title: "GitHub repos"
                    note: "Repos are listed once, when you press refresh."
                }

                ReposBlock {
                    width: parent.width
                    view: root
                }

                OptSection {
                    width: parent.width
                    group: true
                    title: "All profiles"
                }

                OptSection {
                    width: parent.width
                    title: "Profiles"
                    note: "Each profile has a folder. Removing one only takes it off this list; its folder and files stay."
                }

                ProfilesBlock {
                    width: parent.width
                    view: root
                }

                OptSection {
                    width: parent.width
                    title: "Setting a wallpaper"
                    note: "{} is the file and {fit} is crop, fit, stretch or no (for awww). Without {} the file is added at the end."
                }

                OptField {
                    width: parent.width
                    label: "Wallpaper command"
                    value: root.s.wallpaperCommand
                    onCommitted: text => root.save("wallpaperCommand", text)
                }

                OptSwitch {
                    label: "Close after setting"
                    checked: root.s.closeOnSet
                    onToggled: on => root.save("closeOnSet", on)
                }

                OptSection {
                    width: parent.width
                    title: "Wallhaven"
                    note: "Sketchy and NSFW need an API key. A change applies when you leave settings."
                }

                OptField {
                    width: parent.width
                    label: "API key"
                    value: root.s.wallhavenApiKey
                    secret: true
                    placeholder: "Optional"
                    onCommitted: text => root.save("wallhavenApiKey", text)
                }

                OptSection {
                    width: parent.width
                    title: "GitHub"
                    note: "A token raises GitHub's rate limit."
                }

                OptField {
                    width: parent.width
                    label: "Token"
                    value: root.s.githubToken
                    secret: true
                    placeholder: "Optional"
                    onCommitted: text => root.save("githubToken", text)
                }
            }
        }

        Toast {
            id: toast
            z: 1
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
        }
    }

    Connections {
        target: GithubWallpapers

        function onFailed(message: string): void {
            toast.show(message, true);
        }
    }
}
