import QtQuick
import qs.core

// A page of the window: a title, then whatever is put inside, scrolling when
// it doesn't fit.
Item {
    id: root

    property string title
    default property alias content: column.data

    Text {
        id: heading
        text: root.title
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 18
        font.weight: Font.DemiBold
    }

    Flickable {
        anchors.top: heading.bottom
        anchors.topMargin: Theme.spacing
        anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: column.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: column
            width: parent.width
            spacing: 2
        }
    }
}
