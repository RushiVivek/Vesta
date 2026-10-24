import QtQuick
import qs.core

// Pick one of a few. Up to three options sit side by side; more open a list
// under the row. `model` is [{ id, name }]; the page writes the setting in
// onPicked.
Item {
    id: root

    property string label
    property var model: []
    property string current
    signal picked(string id)

    readonly property bool segmented: model.length <= 3
    readonly property string currentName: (model.find(o => o.id === current) ?? { name: current }).name
    property bool expanded: false

    width: parent?.width ?? 0
    implicitHeight: 40 + (expanded && !segmented ? list.height + 4 : 0)

    Text {
        anchors.left: parent.left
        y: 20 - height / 2
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    // Few options: one button each, the chosen one filled.
    Row {
        visible: root.segmented
        anchors.right: parent.right
        y: 6
        spacing: 2

        Repeater {
            model: root.segmented ? root.model : []

            Rectangle {
                required property var modelData
                readonly property bool chosen: modelData.id === root.current
                width: segLabel.implicitWidth + 24
                height: 28
                radius: Theme.radius - 3
                color: chosen ? Theme.accent : segMouse.containsMouse ? Theme.overlay : Theme.surface

                Text {
                    id: segLabel
                    anchors.centerIn: parent
                    text: parent.modelData.name
                    color: parent.chosen ? Theme.onAccent : Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(parent.modelData.id)
                }
            }
        }
    }

    // Many options: a button showing the choice; clicking it opens the list.
    Rectangle {
        visible: !root.segmented
        anchors.right: parent.right
        y: 6
        width: Math.max(140, shown.implicitWidth + 40)
        height: 28
        radius: Theme.radius - 3
        color: dropMouse.containsMouse ? Theme.overlay : Theme.surface

        Text {
            id: shown
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: root.currentName
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.expanded ? "▴" : "▾"
            color: Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        MouseArea {
            id: dropMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.expanded = !root.expanded
        }
    }

    Column {
        id: list
        visible: root.expanded && !root.segmented
        anchors.right: parent.right
        y: 40
        width: 200
        spacing: 1

        Repeater {
            model: root.expanded && !root.segmented ? root.model : []

            Rectangle {
                required property var modelData
                readonly property bool chosen: modelData.id === root.current
                width: list.width
                height: 26
                radius: Theme.radius - 4
                color: chosen ? Theme.accent : itemMouse.containsMouse ? Theme.overlay : Theme.surface

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.name
                    color: parent.chosen ? Theme.onAccent : Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                MouseArea {
                    id: itemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.expanded = false;
                        root.picked(parent.modelData.id);
                    }
                }
            }
        }
    }
}
