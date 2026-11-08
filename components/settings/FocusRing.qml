import QtQuick
import qs.core

// The accent ring round the control that has the keyboard. Put it inside the
// part of the control it should circle and set `on` to the control's
// activeFocus. A mouse click never gives a row the keyboard, so it only
// shows while moving with Tab.
Rectangle {
    property bool on

    visible: on
    anchors.fill: parent
    anchors.margins: -3
    radius: Theme.radius
    color: "transparent"
    border.width: 2
    border.color: Theme.accent
}
