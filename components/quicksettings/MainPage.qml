import QtQuick
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

// The panel's first page: toggles, sliders, then the status rows.
Column {
    spacing: Theme.spacing * 1.5

    Tiles {
        width: parent.width
    }

    Column {
        width: parent.width
        spacing: 4

        Slider {
            width: parent.width
            icon: Icons.volume(Audio.volume, Audio.muted)
            value: Audio.muted ? 0 : Audio.volume
            onMoved: v => Audio.setVolume(v)
            onIconClicked: Audio.toggleMute()
        }
        Slider {
            visible: Brightness.available
            width: parent.width
            icon: Icons.brightness(Brightness.level)
            value: Brightness.level
            onMoved: v => Brightness.set(v)
        }
    }

    StatsRow {
        width: parent.width
    }

    BottomRow {
        width: parent.width
    }

    // Read the CPU and memory only while this page is on screen.
    Binding {
        target: SysStats
        property: "wanted"
        value: QuickSettings.open
    }
}
