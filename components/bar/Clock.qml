import QtQuick
import Quickshell
import qs.core

Label {
    // 24-hour or 12-hour, with seconds when asked for.
    readonly property string format: Settings.clock24h
        ? (Settings.clockSeconds ? "HH:mm:ss" : "HH:mm")
        : (Settings.clockSeconds ? "h:mm:ss AP" : "h:mm AP")

    text: Qt.formatTime(clock.date, format)
    font.weight: Font.DemiBold

    // Ticks once a minute unless seconds are showing.
    SystemClock {
        id: clock
        precision: Settings.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
