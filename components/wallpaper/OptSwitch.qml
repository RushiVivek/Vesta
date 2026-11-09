import QtQuick
import qs.core

// A settings row: a label and an on/off switch.
Row {
    id: root

    property string label
    property bool checked: false
    signal toggled(bool on)

    spacing: 16
    height: 34

    Text {
        width: 190
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        elide: Text.ElideRight
    }

    ModeFrame {
        role: "track"
        id: switchTrack
        active: root.checked
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 24
        radius: 12
        color: root.checked ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)
        borderWidth: activeFocus ? 2 : 0
        borderColor: Theme.text
        activeFocusOnTab: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                event.accepted = true;
                root.toggled(!root.checked);
            }
        }

        ModeFrame {
            role: "knob"
            id: dot
            borderWidth: 0
            x: root.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            radius: 9
            color: root.checked ? Theme.onAccent : Theme.text

            Behavior on x {
                NumberAnimation {
                    duration: 120
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.checked)
        }
    }
}
