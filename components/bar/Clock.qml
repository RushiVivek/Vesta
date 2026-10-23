import QtQuick
import Quickshell

Label {
    text: Qt.formatTime(clock.date, "HH:mm")
    font.weight: Font.DemiBold

    // Ticks once a minute, not every second: nothing here shows seconds.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
