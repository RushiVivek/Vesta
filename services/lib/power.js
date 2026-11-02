.pragma library

// The power screen's actions, clockwise round the ring from the top. `key`
// is the letter held to pick it; `icon` a Nerd Font (Material) code point.
var ACTIONS = [
    { id: "lock", key: "l", name: "Lock", icon: 0xF033E },
    { id: "suspend", key: "u", name: "Suspend", icon: 0xF04B2 },
    { id: "hibernate", key: "h", name: "Hibernate", icon: 0xF0717 },
    { id: "shutdown", key: "s", name: "Shut down", icon: 0xF0425 },
    { id: "reboot", key: "r", name: "Reboot", icon: 0xF0709 },
    { id: "logout", key: "e", name: "Log out", icon: 0xF0343 }
];

// Ending the session. hyprshutdown closes the apps cleanly first, then runs
// the --post-cmd once Hyprland has exited.
var DEFAULT_COMMANDS = {
    shutdown: "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'",
    reboot: "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'",
    logout: "hyprshutdown -t 'Logging out...'"
};

// Index of the action whose letter `text` is (any case), or -1.
function indexForKey(text) {
    const t = String(text ?? "").toLowerCase();
    if (t.length !== 1)
        return -1;
    return ACTIONS.findIndex(a => a.key === t);
}

// The selection after an arrow press: `dir` 1 is clockwise, -1 back. With
// nothing selected yet (-1) it starts at the top, or the last one going back.
function step(index, dir) {
    const n = ACTIONS.length;
    if (index < 0 || index >= n)
        return dir > 0 ? 0 : n - 1;
    return (index + dir + n) % n;
}

// The `powerHold` setting (seconds) as milliseconds, kept to 0.2-5 s; junk
// gives the 1 s default.
function holdMs(seconds) {
    const s = Number(seconds);
    if (!isFinite(s))
        return 1000;
    return Math.round(Math.min(5, Math.max(0.2, s)) * 1000);
}

// The command for "shutdown", "reboot" or "logout" (null for anything else):
// the setting `<action>Command`, or the default when it's empty. `testHook`
// (VESTA_POWER_COMMAND) replaces it, with the action appended.
function endCommand(action, s, testHook) {
    if (!DEFAULT_COMMANDS.hasOwnProperty(action))
        return null;
    if (testHook)
        return ["sh", "-c", testHook + " " + action];
    const custom = String(s?.[action + "Command"] ?? "").trim();
    return ["sh", "-c", custom || DEFAULT_COMMANDS[action]];
}
