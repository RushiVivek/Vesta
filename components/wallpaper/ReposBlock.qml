import QtQuick
import qs.core
import qs.services

// The GitHub repos in the settings view: each one's pinned folder to edit,
// a refresh and a remove button, and a row to add another. `view` is the
// SettingsView, which saves and speaks.
Column {
    id: root

    required property var view

    readonly property var list: WallpaperSettings.s.githubRepos

    spacing: 8

    // "owner/repo" from what was typed or pasted (a github.com address too).
    function clean(text: string): string {
        return text.trim().replace(/^(https?:\/\/)?(www\.)?github\.com\//, "").replace(/\.git$/, "").replace(/\/+$/, "");
    }

    function addNew() {
        const repo = clean(newRepo.typed);
        if (!/^[\w.-]+\/[\w.-]+$/.test(repo)) {
            view.say("Use the form owner/repo, such as octocat/wallpapers");
        } else if (list.some(g => g.repo === repo)) {
            view.say(repo + " is already added");
        } else if (view.save("githubRepos", list.concat([{ repo: repo, folder: newFolder.typed }]))) {
            newRepo.clear();
            newFolder.clear();
        }
    }

    Text {
        visible: root.list.length === 0
        text: "No repos yet."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
    }

    Repeater {
        model: root.list

        Item {
            id: row
            required property var modelData
            readonly property bool listing: GithubWallpapers.refreshing === modelData.repo
            width: root.width
            height: 34

            Text {
                id: name
                width: 170
                anchors.verticalCenter: parent.verticalCenter
                leftPadding: 4
                text: row.modelData.repo
                elide: Text.ElideMiddle
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }

            OptInput {
                anchors.left: name.right
                anchors.leftMargin: 8
                anchors.right: tools.left
                anchors.rightMargin: 8
                value: row.modelData.folder
                placeholder: "Pinned folder (the whole repo if empty)"
                onCommitted: text => root.view.save("githubRepos", root.list.map(g => g.repo === row.modelData.repo ? { repo: g.repo, folder: text } : g))
            }

            Row {
                id: tools
                anchors.right: parent.right
                spacing: 4

                PillButton {
                    activeFocusOnTab: true
                    icon: String.fromCodePoint(0xF0450)
                    label: row.listing ? "Listing..." : ""
                    enabled: !row.listing
                    onClicked: GithubWallpapers.refresh(row.modelData.repo)
                }

                PillButton {
                    activeFocusOnTab: true
                    icon: String.fromCodePoint(0xF01B4)
                    onClicked: root.view.save("githubRepos", root.list.filter(g => g.repo !== row.modelData.repo))
                }
            }
        }
    }

    Item {
        width: root.width
        height: 34

        OptInput {
            id: newRepo
            width: 170
            placeholder: "owner/repo"
            onCommitted: text => value = text
        }

        OptInput {
            id: newFolder
            anchors.left: newRepo.right
            anchors.leftMargin: 8
            anchors.right: addButton.left
            anchors.rightMargin: 8
            placeholder: "Pinned folder (optional)"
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
