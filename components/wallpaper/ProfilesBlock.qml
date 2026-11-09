import QtQuick
import qs.core
import qs.services
import "../../services/lib/wallpaper.js" as W

// The profiles in the settings view: each one's name and folder to edit, a
// remove button, and a row to add another. `view` is the SettingsView, which
// saves and speaks.
Column {
    id: root

    required property var view

    // The profile whose removal is being confirmed, "" for none.
    property string removing: ""
    // Only the user's own: mode profiles can't be renamed, removed or
    // re-pointed, and this list is what gets saved.
    readonly property var list: W.ownProfiles(WallpaperSettings.s.profiles)
    // The rows: a hidden profile only while it is the one in use.
    readonly property var shown: list.filter(p => !p.hidden || p.name === WallpaperSettings.s.realActive)

    spacing: 8

    function say(code: string): string {
        return code === "exists" ? "A profile with that name already exists" : code === "empty" ? "A profile needs a name and a folder" : "";
    }

    // Add the profile in the two boxes, starting with a copy of this
    // profile's settings; the boxes empty when it was saved.
    function addNew() {
        const active = list.find(p => p.name === WallpaperSettings.s.realActive);
        const r = W.addProfile(list, newName.typed, newFolder.typed, active ? active.settings : null);
        if (r.error !== "") {
            view.say(say(r.error));
        } else if (view.save("profiles", r.list)) {
            newName.clear();
            newFolder.clear();
        }
    }

    // Rename, taking its favourites and downloaded files along, and the
    // active mark if it had it.
    function rename(from: string, to: string) {
        const r = W.renameProfile(list, from, to);
        if (r.error !== "") {
            view.say(say(r.error));
            return;
        }
        const next = to.trim();
        const change = { profiles: r.list };
        if (WallpaperSettings.savedActive === from)
            change.activeProfile = next;
        if (view.saveMany(change)) {
            WallpaperState.renameProfile(from, next);
            // Stay in it (a hidden or this-mode pick lives only in memory).
            if (WallpaperSettings.sessionPick === from)
                WallpaperSettings.sessionPick = next;
        }
    }

    // Hide it from the picker's list, [ ], Keep and this list (it opens by
    // typing its name in search), or show it again. Hiding the one in use
    // stays in it for now; showing it makes it the saved one.
    function setHidden(name: string, hidden: bool) {
        const r = W.setHidden(list, name, hidden);
        if (r.error !== "") {
            view.say("Can't hide the last visible profile");
            return;
        }
        const inUse = WallpaperSettings.s.realActive === name;
        if (hidden && inUse && !WallpaperSettings.hiddenActive) {
            WallpaperSettings.beforeHidden = "";
            WallpaperSettings.sessionPick = name;
        }
        const change = { profiles: r.list };
        if (!hidden && inUse)
            change.activeProfile = name;
        view.saveMany(change);
    }

    function refolder(name: string, folder: string) {
        if (folder === "") {
            view.say("A profile needs a folder");
            return;
        }
        view.save("profiles", W.refolderProfile(list, name, folder));
    }

    function remove(name: string) {
        removing = "";
        const r = W.removeProfile(list, name);
        if (r.error !== "")
            view.say("Can't remove the last visible profile");
        else
            view.save("profiles", r.list);
    }

    Repeater {
        model: root.shown

        Item {
            id: row
            required property var modelData
            readonly property bool asking: root.removing === modelData.name
            width: root.width
            height: 34

            OptInput {
                id: nameBox
                width: 170
                value: row.modelData.name
                placeholder: "Name"
                onCommitted: text => root.rename(row.modelData.name, text)
            }

            OptInput {
                anchors.left: nameBox.right
                anchors.leftMargin: 8
                anchors.right: tools.left
                anchors.rightMargin: 8
                value: row.modelData.folder
                placeholder: "Folder"
                onCommitted: text => root.refolder(row.modelData.name, text)
            }

            Row {
                id: tools
                anchors.right: parent.right
                spacing: 4

                Text {
                    visible: WallpaperSettings.s.realActive === row.modelData.name && !row.asking
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: 6
                    text: "In use"
                    color: Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(12)
                }

                PillButton {
                    activeFocusOnTab: true
                    visible: !row.asking
                    // Eye shut while hidden.
                    icon: String.fromCodePoint(row.modelData.hidden ? 0xF0209 : 0xF0208)
                    active: row.modelData.hidden === true
                    onClicked: root.setHidden(row.modelData.name, row.modelData.hidden !== true)
                }

                PillButton {
                    activeFocusOnTab: true
                    visible: !row.asking
                    icon: String.fromCodePoint(0xF01B4)
                    onClicked: {
                        if (W.removeProfile(root.list, row.modelData.name).error !== "")
                            root.view.say("Can't remove the last visible profile");
                        else
                            root.removing = row.modelData.name;
                    }
                }

                PillButton {
                    activeFocusOnTab: true
                    visible: row.asking
                    label: "Remove"
                    accent: true
                    // The button that was pressed has gone: this one is next.
                    onVisibleChanged: {
                        if (visible)
                            forceActiveFocus();
                    }
                    onClicked: root.remove(row.modelData.name)
                }

                PillButton {
                    activeFocusOnTab: true
                    visible: row.asking
                    label: "Keep"
                    onClicked: root.removing = ""
                }
            }
        }
    }

    Text {
        visible: root.removing !== ""
        width: root.width
        text: "Remove “" + root.removing + "” from the list? Its folder and the files in it are left alone."
        wrapMode: Text.Wrap
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
    }

    Item {
        width: root.width
        height: 34

        OptInput {
            id: newName
            width: 170
            placeholder: "New profile"
            onCommitted: text => value = text
        }

        OptInput {
            id: newFolder
            anchors.left: newName.right
            anchors.leftMargin: 8
            anchors.right: addButton.left
            anchors.rightMargin: 8
            placeholder: "Folder, such as ~/Pictures/Playground"
            onCommitted: text => value = text
        }

        PillButton {
            activeFocusOnTab: true
            id: addButton
            anchors.right: parent.right
            icon: String.fromCodePoint(0xF0415)
            label: "Add"
            onClicked: root.addNew()
        }
    }
}
