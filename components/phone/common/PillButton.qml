import QtQuick
import qs.core

// A rounded button on the phone: text, an icon, or both. `primary` fills it
// with the accent colour, `danger` with the urgent one.
ModeFrame {
    id: root

    property string text
    property int glyph: 0
    property bool primary: false
    property bool danger: false
    signal clicked

    readonly property color ink: foreground

    width: row.implicitWidth + (text === "" ? 20 : 32)
    height: 40
    radius: height / 2
    opacity: enabled ? 1 : 0.4
    role: "control"
    filled: primary
    urgent: danger
    borderWidth: 0
    textColor: primary ? Theme.onAccent : "white"
    color: primary ? Theme.accent : danger ? Theme.urgent : mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.12)
    scale: mouse.pressed ? 0.95 : 1

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== 0
            text: root.glyph !== 0 ? String.fromCodePoint(root.glyph) : ""
            color: root.ink
            font.family: Theme.iconFont
            font.pixelSize: 18
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            color: root.ink
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.DemiBold
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
