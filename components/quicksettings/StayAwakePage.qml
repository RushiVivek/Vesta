import QtQuick
import qs.core
import qs.services

// Everything about staying awake: caffeine, keeping the laptop running with
// the lid closed, and smart caffeine. The last three only exist with the
// idle component (it's what acts on them).
ListPage {
    id: root

    title: "Stay awake"

    readonly property bool idle: Registry.components.indexOf("idle") !== -1

    Column {
        width: parent.width
        spacing: 2

        SwitchRow {
            width: parent.width
            title: "Caffeine"
            detail: "No lock, screen-off or sleep while idle"
            on: Caffeine.on
            onToggled: Caffeine.toggle()
        }
        SwitchRow {
            visible: root.idle
            width: parent.width
            title: "Lid stays awake"
            detail: "Closing the lid locks but doesn't sleep"
            on: Caffeine.lidStaysAwake
            onToggled: Caffeine.toggleLidStaysAwake()
        }
        SwitchRow {
            visible: root.idle
            width: parent.width
            title: "Stay awake while fullscreen"
            detail: "A video or game filling the screen"
            on: Settings.smartCaffeineFullscreen
            onToggled: Settings.smartCaffeineFullscreen = !Settings.smartCaffeineFullscreen
        }
        SwitchRow {
            visible: root.idle
            width: parent.width
            title: "Stay awake while media plays"
            detail: "Music too, not only video"
            on: Settings.smartCaffeineMedia
            onToggled: Settings.smartCaffeineMedia = !Settings.smartCaffeineMedia
        }
    }
}
