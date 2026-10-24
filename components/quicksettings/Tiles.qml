import QtQuick
import qs.core
import qs.services

// The toggles, two to a row. Tiles for things this machine doesn't have
// (no Bluetooth adapter, no hyprsunset, notifications not installed) are
// left out rather than shown broken.
Grid {
    id: root

    columns: 2
    spacing: Theme.spacing
    readonly property real tileWidth: (width - spacing) / 2

    Tile {
        visible: Network.wifi !== null
        width: root.tileWidth
        icon: String.fromCodePoint(Network.wifiOn ? 0xF05A9 : 0xF05AA)
        title: "Wi-Fi"
        subtitle: !Network.wifiOn ? "Off" : Network.wifiNetwork ? Network.wifiNetwork.name : "On"
        on: Network.wifiOn
        hasMore: true
        onClicked: Network.setWifiOn(!Network.wifiOn)
        onMoreClicked: QuickSettings.show("wifi")
    }

    Tile {
        visible: Bluetooth.available
        width: root.tileWidth
        icon: String.fromCodePoint(Bluetooth.on ? 0xF00AF : 0xF00B2)
        title: "Bluetooth"
        subtitle: !Bluetooth.on ? "Off" : Bluetooth.connectedDevice ? Bluetooth.connectedDevice.name : "On"
        on: Bluetooth.on
        hasMore: true
        onClicked: Bluetooth.setOn(!Bluetooth.on)
        onMoreClicked: QuickSettings.show("bluetooth")
    }

    // Reading Notifs starts Vesta's notification server, so this tile only
    // exists when the notifications component is installed (as the Bell).
    Loader {
        active: Registry.components.indexOf("notifications") !== -1
        visible: active
        width: root.tileWidth
        sourceComponent: Tile {
            icon: String.fromCodePoint(0xF009B)
            title: "Do not disturb"
            subtitle: Notifs.dnd ? "On" : "Off"
            on: Notifs.dnd
            onClicked: Notifs.toggleDnd()
        }
    }

    // With the idle component, › opens the "Stay awake" page (lid, smart
    // caffeine). "Lid stays awake" shows here too, so it's never on unnoticed.
    Tile {
        width: root.tileWidth
        icon: String.fromCodePoint(0xF0176)
        title: "Caffeine"
        subtitle: Caffeine.on && Caffeine.lidStaysAwake ? "Caffeine · lid awake"
            : Caffeine.lidStaysAwake ? "Lid stays awake" : Caffeine.on ? "Staying awake" : "Off"
        on: Caffeine.on || Caffeine.lidStaysAwake
        hasMore: Registry.components.indexOf("idle") !== -1
        // A lit tile turns off whatever lit it; otherwise caffeine comes on.
        onClicked: {
            if (Caffeine.on || Caffeine.lidStaysAwake) {
                Caffeine.on = false;
                Caffeine.lidStaysAwake = false;
            } else {
                Caffeine.on = true;
            }
        }
        onMoreClicked: QuickSettings.show("awake")
    }

    Tile {
        width: root.tileWidth
        icon: String.fromCodePoint(PowerProfile.profile === "power-saver" ? 0xF032A : PowerProfile.profile === "performance" ? 0xF04C5 : 0xF0F85)
        title: "Power profile"
        subtitle: PowerProfile.label
        on: PowerProfile.profile !== "balanced"
        onClicked: PowerProfile.cycle()
    }

    Tile {
        visible: NightLight.available
        width: root.tileWidth
        icon: String.fromCodePoint(0xF0594)
        title: "Night light"
        subtitle: NightLight.on ? NightLight.temperature + " K" : "Off"
        on: NightLight.on
        onClicked: NightLight.toggle()
    }
}
