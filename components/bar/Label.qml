import QtQuick
import qs.core

// Bar text in the theme's font, in the colour that reads on the bar.
Text {
    color: BarColors.foreground
    font.family: Theme.fontFamily
    font.pixelSize: Theme.body(13)
    font.weight: BarColors.strong ? Font.Bold : Font.Normal
    verticalAlignment: Text.AlignVCenter
}
