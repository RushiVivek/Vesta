import QtQuick
import qs.core

// The phone: its own wallpaper (empty = the desktop's; the wallpaper picker
// sets it with Shift+Enter too), whether Music may look lyrics up online, and
// how often an alarm may snooze.
Page {
    title: "Phone"

    Section {
        title: "Phone"
    }
    TextRow {
        label: "Phone wallpaper"
        text: Settings.phoneWallpaper
        placeholder: "Same as the desktop"
        onCommitted: t => Settings.phoneWallpaper = t.trim()
    }
    SwitchRow {
        label: "Fetch lyrics online"
        checked: Settings.lyricsOnline
        onToggled: on => Settings.lyricsOnline = on
    }
    Text {
        width: parent?.width ?? 0
        wrapMode: Text.Wrap
        text: "Lyrics come from the song's own tags or a .lrc file beside it first. Online, the artist and title are sent to lrclib.net."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Section {
        title: "Clock"
    }
    ChoiceRow {
        label: "Snoozes before giving up"
        model: [{ id: "1", name: "1" }, { id: "3", name: "3" }, { id: "5", name: "5" }, { id: "0", name: "Forever" }]
        current: String(Settings.alarmSnoozeLimit)
        onPicked: id => Settings.alarmSnoozeLimit = Number(id)
    }
}
