import QtQuick
import qs.core
import qs.services

// The Phone app: your real phone through KDE Connect. Its name and battery,
// ring it (to find it), send it files, or open KDE Connect itself (pairing
// and everything else).
Item {
    id: root

    Component.onCompleted: KdeConnect.wantedBy++
    Component.onDestruction: KdeConnect.wantedBy--

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
    }

    Column {
        anchors.centerIn: parent
        width: parent.width - 64
        spacing: 28

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: String.fromCodePoint(0xF011C) // cellphone
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 96
        }

        Column {
            width: parent.width
            spacing: 6

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: KdeConnect.device?.name ?? "Not reachable"
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "white"
                font.family: Theme.titleFont
                font.pixelSize: Theme.title(22)
                font.weight: Theme.titleWeight
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: KdeConnect.device !== null && KdeConnect.battery !== null
                text: (KdeConnect.battery?.charging ? "⚡ " : "") + (KdeConnect.battery?.charge ?? 0) + " %"
                color: Qt.rgba(1, 1, 1, 0.75)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(15)
            }
        }

        Column {
            width: parent.width
            spacing: 10

            PhoneAction {
                enabled: KdeConnect.device !== null
                glyph: 0xF009A // bell-ring
                label: "Ring"
                onClicked: KdeConnect.ring()
            }
            PhoneAction {
                enabled: KdeConnect.device !== null
                glyph: 0xF0552 // upload
                label: "Send a file"
                onClicked: KdeConnect.sendFiles()
            }
            PhoneAction {
                glyph: 0xF0493 // cog
                label: "Open KDE Connect"
                onClicked: KdeConnect.openSettings()
            }
        }
    }
}
