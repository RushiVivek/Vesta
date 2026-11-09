import QtQuick
import qs.core // explicit: tests swap in stand-in singletons (tests/stubs)

// A heading, in the mode's lettering on the mode's `title` frame (Normal:
// plain text; Spider-Man: comic letters on a red strip). Sized by its text
// plus the padding the frame wants.
ModeFrame {
    id: root

    property string text
    property int pixelSize: 14
    // Room the frame leaves around the text: none on Normal's plain heading.
    readonly property int padding: frame ? 6 : 0

    role: "title"
    implicitWidth: label.implicitWidth + 2 * padding
    implicitHeight: label.implicitHeight + (frame ? padding : 0)

    Text {
        id: label
        x: root.padding
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, root.width - 2 * root.padding)
        text: root.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.foreground
        font.family: Theme.titleFont
        font.weight: Theme.titleWeight
        font.pixelSize: Math.round(root.pixelSize * Theme.titleScale)
    }
}
