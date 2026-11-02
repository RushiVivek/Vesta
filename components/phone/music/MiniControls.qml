import QtQuick
import qs.core
import qs.services

// Small previous / play-pause / next buttons, for the Lyrics header.
Row {
    spacing: 2

    ControlButton {
        visible: Media.canGoPrevious
        glyph: 0xF04AE // skip-previous
        size: 20
        onClicked: Media.previous()
    }
    ControlButton {
        glyph: Media.playing ? 0xF03E4 : 0xF040A // pause : play
        size: 22
        onClicked: Media.togglePlaying()
    }
    ControlButton {
        visible: Media.canGoNext
        glyph: 0xF04AD // skip-next
        size: 20
        onClicked: Media.next()
    }
}
