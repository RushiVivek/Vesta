import QtQuick
import qs.core

// A level from 0 to 1: drag or click the track, scroll for ±5 %. The icon is
// its own button (volume uses it to mute).
Item {
    id: root

    property string icon
    property real value: 0
    signal moved(real v)
    signal iconClicked

    implicitHeight: 28

    Text {
        id: glyph
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: Theme.text
        font.family: Theme.iconFont
        font.pixelSize: 17

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: root.iconClicked()
        }
    }

    ModeFrame {
        id: track
        role: "track"
        borderWidth: 0
        anchors.left: glyph.right
        anchors.leftMargin: 10
        anchors.right: label.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 8
        radius: Theme.corner(4)
        color: Theme.surface

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: track.radius
            color: Theme.accent
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -8
            cursorShape: Qt.PointingHandCursor
            function at(x) {
                return Math.max(0, Math.min(1, (x - 8) / track.width));
            }
            onPressed: mouse => root.moved(at(mouse.x))
            onPositionChanged: mouse => {
                if (pressed)
                    root.moved(at(mouse.x));
            }
            onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? 0.05 : -0.05))))
        }
    }

    Text {
        id: label
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        horizontalAlignment: Text.AlignRight
        text: Math.round(root.value * 100) + "%"
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(11)
    }
}
