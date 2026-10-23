.pragma library

// Ordering for the quick settings lists, and small helpers they share.

function byName(a, b) {
    return String(a).localeCompare(String(b), undefined, { sensitivity: "base" });
}

// Wi-Fi networks: connected first, then saved ones, then the rest; strongest
// first inside each group. A name broadcast twice (2.4 and 5 GHz) shows once:
// the connected one, else the strongest. Hidden networks (no name) are left
// out, since there's nothing to click on.
function sortNetworks(list) {
    const byKey = {};
    for (const n of list) {
        if (!n.name)
            continue;
        const seen = byKey[n.name];
        if (!seen || (n.connected && !seen.connected) || (!seen.connected && (n.strength ?? 0) > (seen.strength ?? 0)))
            byKey[n.name] = n;
    }
    const rank = n => n.connected ? 0 : n.known ? 1 : 2;
    return Object.values(byKey).sort((a, b) =>
        rank(a) - rank(b) || (b.strength ?? 0) - (a.strength ?? 0) || byName(a.name, b.name));
}

// Bluetooth devices: connected, then paired, then nearby; alphabetical inside.
function sortDevices(list) {
    const rank = d => d.connected ? 0 : d.paired ? 1 : 2;
    return list.slice().sort((a, b) =>
        rank(a) - rank(b) || byName(deviceLabel(a.name, a.address), deviceLabel(b.name, b.address)));
}

// Devices that don't announce a name still need something to click on.
function deviceLabel(name, address) {
    const trimmed = String(name ?? "").trim();
    return trimmed !== "" ? trimmed : String(address ?? "");
}

// What clicking a network does: nothing when connected; join a saved or
// open one as it is; otherwise ask for the password. A saved one whose last
// attempt failed asks too (its password may have changed).
function rowAction(net, failedBefore) {
    if (net.connected)
        return "none";
    if (!net.secure || (net.known && !failedBefore))
        return "join";
    return "ask";
}

// How to join: with the typed password whenever there is one. NetworkManager
// saves a profile on the first attempt, so a network can look "known" after
// a wrong password; connecting it as-is would retry the wrong one forever.
function joinWith(net, password) {
    return password !== "" ? "psk" : "connect";
}

// Power profiles in the order a click cycles them; "performance" only where
// the machine offers it.
function nextProfile(current, hasPerformance) {
    const order = hasPerformance ? ["power-saver", "balanced", "performance"] : ["power-saver", "balanced"];
    const i = order.indexOf(current);
    return order[(i + 1) % order.length];
}
