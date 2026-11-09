import QtQuick
import qs.core // explicit: tests swap in stand-in singletons (tests/stubs)

// A heading, in the mode's lettering on the mode's `title` frame (Normal:
// plain text; Spider-Man: comic letters on a red strip). Sized by its text
// plus the padding the frame wants; on Normal (no title frame) it's exactly
// the Text it replaced. Its colour is `textColor`, unless the frame says
// otherwise.
ModeFrame {
    id: root

    property string text
    property int pixelSize: 14
    property int capitalization: Font.MixedCase
    // Room below the heading, as a Text's bottomPadding.
    property int bottomPadding: 0
    // Room the frame leaves around the text: none on Normal's plain heading.
    readonly property int padding: frame ? 6 : 0

    role: "title"
    implicitWidth: label.implicitWidth + 2 * padding
    implicitHeight: label.implicitHeight + padding + bottomPadding

    // (A frame fills the whole heading, bottom padding included.)
    // The frame's ink drop under the letters, if it wants one.
    Text {
        x: label.x + 2
        y: label.y + 2
        width: label.width
        visible: root.letterShadow.a > 0
        text: label.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.letterShadow
        font: label.font
    }
    Text {
        id: label
        objectName: "label"
        x: root.padding
        y: root.padding / 2
        width: Math.max(0, root.width - 2 * root.padding)
        text: root.text
        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: root.foreground
        font.family: Theme.titleFont
        font.weight: Theme.titleWeight
        font.pixelSize: Math.round(root.pixelSize * Theme.titleScale)
        font.capitalization: root.capitalization
    }
}
