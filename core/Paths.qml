pragma Singleton

import Quickshell

// Where the shell keeps things. Follows the XDG variables so a user who moved
// their config or cache directories gets the shell's files moved too.
Singleton {
    readonly property string shellDir: Quickshell.shellDir
    readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/vesta"
    // Things worth keeping across reboots that aren't settings (notification history).
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/vesta"
    readonly property string cacheDir: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/vesta"
}
