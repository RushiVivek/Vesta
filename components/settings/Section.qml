import QtQuick
import qs.core

// A heading that groups the rows under it. Put it in a Page.
Item {
    property string title

    width: parent?.width ?? 0
    implicitHeight: 30

    Text {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        text: parent.title
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.capitalization: Font.AllUppercase
    }
}
