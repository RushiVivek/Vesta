import QtQuick
import qs.core
import qs.services

// A list page: a "‹ Title" row back to the main page, then a scrolling body.
Column {
    id: root

    property string title
    default property alias content: body.data
    readonly property real bodyHeight: body.childrenRect.height

    spacing: Theme.spacing

    Text {
        text: "‹  " + root.title
        color: back.containsMouse ? Theme.text : Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        font.weight: Font.DemiBold

        MouseArea {
            id: back
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: QuickSettings.show("main")
        }
    }

    Flickable {
        width: parent.width
        height: Math.min(root.bodyHeight, 420)
        contentHeight: root.bodyHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Item {
            id: body
            width: parent.width
        }
    }
}
