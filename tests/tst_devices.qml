import QtQuick
import QtTest
import "../services/lib/devices.js" as D

TestCase {
    name: "Devices"

    function names(list) {
        return list.map(n => n.name);
    }

    function test_sortNetworksOrder() {
        const list = [
            { name: "B", known: false, strength: 90 },
            { name: "A", known: true, strength: 20 },
            { name: "C", connected: true, strength: 10 }
        ];
        compare(names(D.sortNetworks(list)), ["C", "A", "B"]);
    }

    function test_sortNetworksStrengthThenName() {
        const list = [
            { name: "Y", strength: 50 },
            { name: "X", strength: 50 },
            { name: "Z", strength: 70 }
        ];
        compare(names(D.sortNetworks(list)), ["Z", "X", "Y"]);
    }

    function test_sortNetworksDedupes() {
        const twice = D.sortNetworks([{ name: "Home", strength: 40 }, { name: "Home", strength: 80 }]);
        compare(twice.length, 1);
        compare(twice[0].strength, 80);
        const connected = D.sortNetworks([{ name: "Home", strength: 80 }, { name: "Home", strength: 30, connected: true }]);
        compare(connected.length, 1);
        compare(connected[0].connected, true);
    }

    function test_sortNetworksDropsHidden() {
        compare(names(D.sortNetworks([{ name: "", strength: 90 }, { name: "A", strength: 10 }])), ["A"]);
    }

    function test_sortDevicesOrder() {
        const list = [
            { name: "zeta", address: "1" },
            { name: "Buds", address: "2", paired: true },
            { name: "alpha", address: "3" },
            { name: "Mouse", address: "4", connected: true, paired: true },
            { name: "Keys", address: "5", paired: true }
        ];
        compare(names(D.sortDevices(list)), ["Mouse", "Buds", "Keys", "alpha", "zeta"]);
    }

    function test_deviceLabelFallsBack() {
        compare(D.deviceLabel("  ", "AA:BB"), "AA:BB");
        compare(D.deviceLabel(" Buds ", "x"), "Buds");
        compare(D.deviceLabel(undefined, "AA:BB"), "AA:BB");
    }

    function test_nextProfile() {
        compare(D.nextProfile("power-saver", true), "balanced");
        compare(D.nextProfile("balanced", true), "performance");
        compare(D.nextProfile("performance", true), "power-saver");
        compare(D.nextProfile("balanced", false), "power-saver");
    }

    // What clicking / submitting a network does.
    function test_rowActionNewSecuredAsks() {
        compare(D.rowAction({ secure: true, known: false }, false), "ask");
    }
    function test_rowActionSavedJoins() {
        compare(D.rowAction({ secure: true, known: true }, false), "join");
        compare(D.rowAction({ secure: false, known: false }, false), "join");
        compare(D.rowAction({ connected: true, secure: true, known: true }, false), "none");
    }
    // A saved network whose password changed: ask again instead of
    // silently retrying the stored one.
    function test_rowActionSavedButFailedAsks() {
        compare(D.rowAction({ secure: true, known: true }, true), "ask");
    }
    // A typed password is always used, even once NetworkManager has saved
    // the (wrong) one from a failed attempt.
    function test_joinUsesTypedPassword() {
        compare(D.joinWith({ secure: true, known: true }, "fixed"), "psk");
        compare(D.joinWith({ secure: true, known: false }, "pw"), "psk");
        compare(D.joinWith({ secure: true, known: true }, ""), "connect");
        compare(D.joinWith({ secure: false, known: false }, ""), "connect");
    }
}
