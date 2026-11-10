import QtQuick
import qs.core
import qs.services

// The phone: its own wallpaper and whether it's darkened, for the current
// mode (empty = the desktop's; the wallpaper picker sets it with Shift+Enter
// too), whether Music may look lyrics up online, and
// how often an alarm may snooze, the city for the weather, and where notes,
// screenshots and recordings are kept.
Page {
    title: "Phone"

    Section {
        title: "Phone"
    }
    TextRow {
        label: "Wallpaper in " + (Mode.def?.displayName ?? "this mode")
        text: PhonePanel.ownWallpaper
        placeholder: "Same as the desktop"
        onCommitted: t => PhonePanel.setWallpaper(t.trim())
    }
    SwitchRow {
        label: "Darken wallpaper in " + (Mode.def?.displayName ?? "this mode")
        checked: PhonePanel.dim
        onToggled: on => PhonePanel.setDim(on)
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
        font.pixelSize: Theme.body(12)
    }

    Section {
        title: "Clock"
    }
    ChoiceRow {
        label: "Alarm snoozes (default)"
        model: [{ id: "1", name: "1" }, { id: "3", name: "3" }, { id: "5", name: "5" }, { id: "0", name: "Forever" }]
        current: String(Settings.alarmSnoozeLimit)
        onPicked: id => Settings.alarmSnoozeLimit = Number(id)
    }

    Section {
        title: "Weather"
    }
    TextRow {
        label: Settings.weatherPlace !== "" ? "City: " + Settings.weatherPlace : "City"
        placeholder: Weather.searching ? "Searching…" : "Search for your city"
        onCommitted: t => Weather.search(t)
    }
    Repeater {
        model: Weather.results

        // A city found: click it, or Tab to it and press Space or Enter.
        Rectangle {
            id: result
            required property var modelData
            width: parent?.width ?? 0
            height: 36
            radius: Theme.radius - 3
            color: pick.containsMouse ? Theme.overlay : Theme.surface
            activeFocusOnTab: true
            Keys.onSpacePressed: Weather.choose(modelData)
            Keys.onReturnPressed: Weather.choose(modelData)
            Keys.onEnterPressed: Weather.choose(modelData)

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: parent.modelData.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }
            MouseArea {
                id: pick
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Weather.choose(parent.modelData)
            }
            FocusRing {
                on: result.activeFocus
            }
        }
    }
    ChoiceRow {
        label: "Units"
        model: [{ id: "c", name: "°C" }, { id: "f", name: "°F" }]
        current: Settings.weatherUnits
        onPicked: id => Settings.weatherUnits = id
    }
    Text {
        width: parent?.width ?? 0
        wrapMode: Text.Wrap
        text: "Your city is sent to open-meteo.com, only while the phone shows the weather."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
    }

    Section {
        title: "Notes"
    }
    TextRow {
        label: "Notes folder"
        text: Settings.notesFolder
        placeholder: "~/.local/share/vesta/notes"
        onCommitted: t => Settings.notesFolder = t.trim()
    }

    Section {
        title: "Camera"
    }
    TextRow {
        label: "Screenshots folder"
        text: Settings.screenshotsFolder
        placeholder: "~/Pictures/Screenshots"
        onCommitted: t => Settings.screenshotsFolder = t.trim()
    }
    TextRow {
        label: "Recordings folder"
        text: Settings.recordingsFolder
        placeholder: "~/Videos/Recordings"
        onCommitted: t => Settings.recordingsFolder = t.trim()
    }
}
