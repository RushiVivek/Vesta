import QtQuick
import qs.core
import "../../services/lib/keynav.js" as K

// A labelled level from 0 to 1: drag or click the track, scroll for ±5 %.
// The icon mutes. Once Tab reaches it, ← and → move it 5 % and M mutes.
// The page writes the volume in onMoved.
Item {
    id: root

    property string label
    property string icon
    property real value: 0
    property bool muted: false
    signal moved(real v)
    signal muteClicked

    width: parent?.width ?? 0
    implicitHeight: 40
    activeFocusOnTab: true

    Keys.onLeftPressed: moved(K.level(value, -1))
    Keys.onRightPressed: moved(K.level(value, 1))
    Keys.onPressed: event => {
        // Keys.onPressed lets every key through unless told: mark the ones
        // used here.
        event.accepted = true;
        if (event.key === Qt.Key_M && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
            muteClicked();
        else
            event.accepted = false;
    }

    Text {
        id: name
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 170
        elide: Text.ElideRight
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    Text {
        id: glyph
        anchors.left: name.right
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: root.muted ? Theme.subtext : Theme.text
        font.family: Theme.iconFont
        font.pixelSize: 17

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: root.muteClicked()
        }
    }

    ModeFrame {
        id: track
        role: "track"
        borderWidth: 0
        anchors.left: glyph.right
        anchors.leftMargin: 10
        anchors.right: percent.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        height: 8
        radius: Theme.corner(4)
        color: Theme.surface

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: track.radius
            color: root.muted ? Theme.overlay : Theme.accent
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
            onWheel: wheel => root.moved(K.level(root.value, wheel.angleDelta.y > 0 ? 1 : -1))
        }
        FocusRing {
            on: root.activeFocus
            radius: 7
        }
    }

    Text {
        id: percent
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
