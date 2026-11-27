import QtQuick
import qs.core

// The big THWIP! of an entrance, centred on (x, y): white comic lettering
// with an ink outline and shadow, as SpriteLayer draws its words. Hidden
// while its opacity is 0.
Item {
    property real size: 96
    visible: opacity > 0
    opacity: 0
    rotation: -8

    Text {
        x: -implicitWidth / 2 + 5
        y: -implicitHeight / 2 + 5
        text: "THWIP!"
        font.family: Theme.titleFont
        font.pixelSize: Math.round(parent.size * (Theme.titleScale || 1))
        color: Theme.ink
    }
    Text {
        x: -implicitWidth / 2
        y: -implicitHeight / 2
        text: "THWIP!"
        font.family: Theme.titleFont
        font.pixelSize: Math.round(parent.size * (Theme.titleScale || 1))
        color: "#f2f2f2"
        style: Text.Outline
        styleColor: Theme.ink
    }
}
