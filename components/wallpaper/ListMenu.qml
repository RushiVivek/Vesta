import QtQuick
import qs.core

// A small list of profile names in a popover: Up/Down and Enter work while it's
// open (the window passes them on), clicks pick too. `marked` gets a tick.
// ProfileMenu and KeepMenu are this with their own title.
ModeFrame {
    id: root
    role: "panel"

    property string title
    property var names: []
    property string marked
    // The row Enter would pick.
    property int selected: 0
    signal chosen(string name)

    // Up/Down from the window.
    function step(by: int) {
        selected = Math.max(0, Math.min(names.length - 1, selected + by));
        keepInView();
    }

    // A long list scrolls: the selected row stays in view.
    function keepInView() {
        const top = heading.height + selected * 40;
        if (top < flick.contentY)
            flick.contentY = top - heading.height;
        else if (top + 40 > flick.contentY + flick.height)
            flick.contentY = top + 40 - flick.height;
    }

    // Enter from the window.
    function accept() {
        if (selected < names.length)
            chosen(names[selected]);
    }

    // Opens on the marked one, else the first.
    onVisibleChanged: {
        if (visible) {
            selected = Math.max(0, names.indexOf(marked));
            flick.contentY = 0;
            keepInView();
        }
    }

    width: 280
    // Taller than this scrolls.
    property real maxHeight: 520
    implicitHeight: Math.min(column.implicitHeight + 12, maxHeight)
    radius: 16
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.94)
    borderWidth: 1
    borderColor: Qt.rgba(1, 1, 1, 0.1)

    // Clicks inside never fall through to the backdrop (which closes it).
    MouseArea {
        anchors.fill: parent
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: 6
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: column
            width: flick.width

            Text {
                id: heading
                width: column.width
                topPadding: 6
                bottomPadding: 6
                leftPadding: 14
                text: root.title
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
            }

            Repeater {
                model: root.names

                Rectangle {
                    id: row

                    required property string modelData
                    required property int index
                    readonly property bool on: root.selected === index

                    width: column.width
                    height: 40
                    radius: 11
                    color: on ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : hover.containsMouse ? Theme.surface : "transparent"

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.right: tick.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData
                        elide: Text.ElideRight
                        color: row.on ? Theme.accent : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(13)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        id: tick
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.modelData === root.marked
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
                        onClicked: root.chosen(row.modelData)
                    }
                }
            }
        }
    }
}
