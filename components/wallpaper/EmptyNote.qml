import QtQuick
import qs.core

// Shown instead of the carousel when a source has nothing to show, on a
// panel of its own so it reads over any wallpaper.
ModeFrame {
    id: root
    role: "panel"

    property string icon
    property string title
    property string detail
    // A button under the text, when there is something to do about it.
    property string action
    signal acted

    implicitWidth: 520
    implicitHeight: column.implicitHeight + 56
    radius: 22
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.88)
    borderWidth: 1
    borderColor: Qt.rgba(1, 1, 1, 0.08)

    Column {
        id: column
        anchors.centerIn: parent
        width: root.width - 64
        spacing: 8

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            color: Theme.accent
            font.family: Theme.iconFont
            font.pixelSize: 44
            bottomPadding: 4
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(17)
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            visible: root.detail !== ""
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WrapAnywhere
            text: root.detail
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }

        PillButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.action !== ""
            accent: true
            label: root.action
            onClicked: root.acted()
        }
    }
}
