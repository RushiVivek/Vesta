import QtQuick
import qs.core

// A heading that groups the rows under it. Put it in a Page.
Item {
    property string title

    width: parent?.width ?? 0
    implicitHeight: 30

    ModeTitle {
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        text: parent.title
        textColor: Theme.accent
        pixelSize: 11
        capitalization: Font.AllUppercase
    }
}
