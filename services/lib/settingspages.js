.pragma library

// The Settings window's pages, in sidebar order. Settings draws them and the
// launcher offers "Open <name> settings" for them, so both read this one list.
// `needs`: the components that read the page, any one is enough ([] = always).
// `file` "" is not a page: Wallpaper opens the picker's own settings.
var PAGES = [
    { id: "look", name: "Look", icon: 0xF03D8, file: "LookPage.qml", needs: [] },
    { id: "bar", name: "Bar", icon: 0xF0C9, file: "BarPage.qml", needs: ["bar"] },
    { id: "notifications", name: "Notifications", icon: 0xF009C, file: "NotificationsPage.qml", needs: ["notifications"] },
    { id: "overview", name: "Overview", icon: 0xF0570, file: "OverviewPage.qml", needs: ["overview", "hotcorners"] },
    { id: "specials", name: "Special workspaces", icon: 0xF0328, file: "SpecialsPage.qml", needs: ["specials"] },
    { id: "displays", name: "Displays", icon: 0xF0379, file: "DisplaysPage.qml", needs: [] },
    { id: "audio", name: "Audio", icon: 0xF057E, file: "AudioPage.qml", needs: [] },
    { id: "power", name: "Power", icon: 0xF0425, file: "PowerPage.qml", needs: ["idle", "power"] },
    { id: "nightlight", name: "Night light", icon: 0xF0594, file: "NightLightPage.qml", needs: [] },
    { id: "keyboard", name: "Keyboard & touchpad", icon: 0xF030C, file: "KeyboardPage.qml", needs: [] },
    { id: "phone", name: "Phone", icon: 0xF011C, file: "PhonePage.qml", needs: ["phone"] },
    { id: "wallpaper", name: "Wallpaper", icon: 0xF02E9, file: "", needs: ["wallpaper"] }
];

// The pages to show when `components` are installed.
function shown(components) {
    return PAGES.filter(p => p.needs.length === 0 || p.needs.some(c => components.indexOf(c) !== -1));
}
