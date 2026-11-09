import QtQuick

// The comic dot pattern: white dots on a 7 px grid over whatever is below.
// `strength` is how visible they are; kept low wherever text sits on top.
Item {
    property real strength: 0.12
    clip: true

    Image {
        anchors.fill: parent
        source: "art/halftone.png"
        fillMode: Image.Tile
        opacity: parent.strength
        smooth: false
    }
}
