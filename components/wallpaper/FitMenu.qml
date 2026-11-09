import QtQuick
import qs.core
import qs.services

// How the wallpaper fills the screen: Fill, Fit, Stretch or Center. Shown
// above the Fit button. Up/Down and Enter work while it's open (the window
// passes them on); the backdrop shows a choice as soon as it's made.
ModeFrame {
    id: root
    role: "panel"

    property string fit: "fill"
    signal chosen(string fit)

    readonly property var choices: [
        { id: "fill", name: "Fill", about: "Covers the screen, edges cropped" },
        { id: "fit", name: "Fit", about: "The whole picture, bars around it" },
        { id: "stretch", name: "Stretch", about: "Covers the screen, out of proportion" },
        { id: "center", name: "Center", about: "Its own size, in the middle" }
    ]
    // A custom command without {fit} can't pass the choice on.
    readonly property bool commandUsesFit: WallpaperSettings.s.wallpaperCommand.indexOf("{fit}") >= 0

    // Up/Down from the window.
    function step(by: int) {
        const i = choices.findIndex(c => c.id === fit);
        chosen(choices[Math.max(0, Math.min(choices.length - 1, i + by))].id);
    }

    width: 300
    implicitHeight: column.implicitHeight + 12
    radius: 16
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.94)
    borderWidth: 1
    borderColor: Qt.rgba(1, 1, 1, 0.1)

    // Clicks inside never fall through to the backdrop (which closes it).
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6

        Repeater {
            model: root.choices

            Rectangle {
                id: choice

                required property var modelData
                readonly property bool on: root.fit === modelData.id

                width: column.width
                height: 50
                radius: 11
                color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : hover.containsMouse ? Theme.surface : "transparent"

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Row {
                        spacing: 8

                        Text {
                            text: choice.modelData.name
                            color: choice.on ? Theme.accent : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(13)
                            font.weight: Font.DemiBold
                        }

                        // What a wallpaper never given a fit uses.
                        Text {
                            visible: choice.modelData.id === WallpaperSettings.s.defaultFit
                            anchors.baseline: parent.children[0].baseline
                            text: "default"
                            color: Theme.subtext
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(10)
                        }
                    }

                    Text {
                        text: choice.modelData.about
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(11)
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    visible: choice.on
                    text: String.fromCodePoint(0xF012C)
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 18
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.chosen(choice.modelData.id)
                }
            }
        }

        Text {
            visible: !root.commandUsesFit
            width: column.width
            topPadding: 8
            bottomPadding: 6
            leftPadding: 14
            rightPadding: 14
            wrapMode: Text.WordWrap
            text: "Your wallpaper command has no {fit}, so this only changes the preview"
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
        }
    }
}
