import QtQuick
import Quickshell.Bluetooth
import qs.core
import "../../services/lib/devices.js" as D

// One Bluetooth device: click to connect, disconnect, or pair a new one.
// A device whose pairing failed offers to pair in bluetuith instead.
Column {
    id: root

    property var dev
    property bool needsCode: false
    signal activated
    signal forgotten
    signal pairElsewhere

    readonly property var d: root.dev.ref
    readonly property string status: d.pairing ? "Pairing…"
        : d.state === BluetoothDeviceState.Connecting ? "Connecting…"
        : d.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…"
        : d.connected ? (d.batteryAvailable ? "Connected · " + Math.round(d.battery * 100) + " %" : "Connected")
        : d.paired ? "Paired" : ""

    // BlueZ names the kind of device; pick a matching glyph.
    readonly property string glyph: {
        const icon = String(d.icon);
        if (icon.indexOf("headset") !== -1 || icon.indexOf("headphone") !== -1)
            return String.fromCodePoint(0xF02CB);
        if (icon.indexOf("mouse") !== -1)
            return String.fromCodePoint(0xF037D);
        if (icon.indexOf("keyboard") !== -1)
            return String.fromCodePoint(0xF030C);
        if (icon.indexOf("phone") !== -1)
            return String.fromCodePoint(0xF03F2);
        if (icon.indexOf("audio") !== -1 || icon.indexOf("speaker") !== -1)
            return String.fromCodePoint(0xF04C3);
        return String.fromCodePoint(0xF00AF);
    }

    ModeFrame {
        role: "control"
        id: row
        active: root.d.connected
        borderWidth: 0
        width: parent.width
        height: 38
        radius: Theme.radius - 3
        color: root.d.connected || mouse.containsMouse ? Theme.surface : "transparent"

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activated()
        }

        Text {
            id: icon
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            color: root.d.connected ? row.emphasis : row.foreground
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        Text {
            anchors.left: icon.right
            anchors.leftMargin: 10
            anchors.right: status.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: D.deviceLabel(root.dev.name, root.dev.address)
            // Nearby devices pick their own names: never read them as markup.
            textFormat: Text.PlainText
            color: root.d.paired ? row.foreground : row.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            elide: Text.ElideRight
            font.capitalization: row.capitalization
            font.weight: row.strong ? Font.ExtraBold : Font.Normal
        }

        Row {
            id: status
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: root.status
                color: row.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
                font.capitalization: row.capitalization
                font.weight: row.strong ? Font.ExtraBold : Font.Normal
            }
            // Its own click area, above the row's.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.d.paired && !root.d.pairing
                text: "Forget"
                color: forget.containsMouse ? Theme.urgent : row.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)

                MouseArea {
                    id: forget
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.forgotten()
                }
                font.capitalization: row.capitalization
                font.weight: row.strong ? Font.ExtraBold : Font.Normal
            }
        }
    }

    // Quickshell can't answer a PIN prompt; bluetuith can.
    ModeFrame {
        role: "control"
        id: codeHint
        active: elsewhere.containsMouse
        textColor: elsewhere.containsMouse ? Theme.onAccent : Theme.text
        borderWidth: 0
        visible: root.needsCode
        x: 34
        width: parent.width - 34
        height: visible ? 30 : 0
        radius: Theme.radius - 4
        color: elsewhere.containsMouse ? Theme.accent : Theme.surface

        Text {
            anchors.centerIn: parent
            text: "Needs a code — pair in bluetuith"
            color: codeHint.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: codeHint.capitalization
            font.weight: codeHint.strong ? Font.ExtraBold : Font.Normal
        }
        MouseArea {
            id: elsewhere
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pairElsewhere()
        }
    }
}
