import QtQuick
import qs.core

// The picker's keys, shown with ? (and the ? button). Any click or key
// hides it again.
Rectangle {
    id: root

    signal dismissed

    readonly property var keys: [
        ["← →", "Move (or the wheel, or click one)"],
        ["Home  End", "First / last"],
        ["Enter", "Set it (or click the middle one)"]
    ].concat(Registry.components.indexOf("phone") !== -1 ? [["Shift+Enter", "Set as phone wallpaper"]] : []).concat([
        ["F", "Favourite"],
        ["R", "Jump to a random one"],
        ["K", "Keep: copy to another profile"],
        ["P", "Switch profile"],
        ["[  ]", "Previous / next profile"],
        ["G  C", "GitHub: repo, folder"],
        ["F5", "GitHub: list the repo again"],
        ["/", "Search"],
        ["Tab", "Next source (Shift+Tab: back)"],
        ["H", "Hide everything but the wallpaper (H or Esc: back)"],
        ["?", "These keys"],
        ["Esc", "Close a menu or search, else the picker"]
    ])

    width: 440
    implicitHeight: column.implicitHeight + 44
    radius: 20
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.95)
    border.width: 1
    border.color: Qt.rgba(1, 1, 1, 0.1)

    MouseArea {
        anchors.fill: parent
        onClicked: root.dismissed()
    }

    Column {
        id: column
        anchors.centerIn: parent
        width: parent.width - 48
        spacing: 9

        Text {
            text: "Keys"
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 16
            font.weight: Font.DemiBold
            bottomPadding: 4
        }

        Repeater {
            model: root.keys

            Row {
                required property var modelData
                spacing: 14

                Item {
                    width: 96
                    height: 24

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: cap.implicitWidth + 16
                        height: 24
                        radius: 6
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.overlay

                        Text {
                            id: cap
                            anchors.centerIn: parent
                            text: modelData[0]
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData[1]
                    color: Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                }
            }
        }
    }
}
