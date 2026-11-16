import QtQuick
import QtTest
import "../services/lib/power.js" as P

TestCase {
    name: "Power"

    function test_actions() {
        compare(P.ACTIONS.map(a => a.key).join(""), "luhsre");
        compare(P.ACTIONS.map(a => a.id), ["lock", "suspend", "hibernate", "shutdown", "reboot", "logout"]);
    }

    function test_indexForKey() {
        compare(P.indexForKey("s"), 3);
        compare(P.indexForKey("S"), 3);
        compare(P.indexForKey("e"), 5);
        compare(P.indexForKey("x"), -1);
        compare(P.indexForKey(""), -1);
        compare(P.indexForKey("ls"), -1);
        compare(P.indexForKey(undefined), -1);
    }

    function test_step() {
        compare(P.step(-1, 1), 0);
        compare(P.step(-1, -1), 5);
        compare(P.step(0, 1), 1);
        compare(P.step(5, 1), 0);
        compare(P.step(0, -1), 5);
        compare(P.step(9, 1), 0);
    }

    // Ring: 0 Lock top, 1 Suspend upper right, 2 Hibernate lower right,
    // 3 Shut down bottom, 4 Reboot lower left, 5 Log out upper left.
    function test_vertical() {
        compare(P.vertical(1, 1), 2);
        compare(P.vertical(2, -1), 1);
        compare(P.vertical(5, 1), 4);
        compare(P.vertical(4, -1), 5);
        compare(P.vertical(0, 1), 3);
        compare(P.vertical(3, -1), 0);
        // Nothing straight above/below: the nearest one diagonally.
        compare(P.vertical(1, -1), 0);
        compare(P.vertical(5, -1), 0);
        compare(P.vertical(2, 1), 3);
        compare(P.vertical(4, 1), 3);
        // Nothing further: stays.
        compare(P.vertical(0, -1), 0);
        compare(P.vertical(3, 1), 3);
        // Nothing selected.
        compare(P.vertical(-1, 1), 0);
        compare(P.vertical(-1, -1), 3);
    }

    function test_holdMs() {
        compare(P.holdMs(1), 1000);
        compare(P.holdMs(0.5), 500);
        compare(P.holdMs(0), 200);
        compare(P.holdMs(60), 5000);
        compare(P.holdMs("x"), 1000);
        compare(P.holdMs(undefined), 1000);
    }

    function test_endCommand() {
        compare(P.endCommand("shutdown", {}, ""), ["sh", "-c", P.DEFAULT_COMMANDS.shutdown]);
        compare(P.endCommand("reboot", { rebootCommand: "  " }, ""), ["sh", "-c", P.DEFAULT_COMMANDS.reboot]);
        compare(P.endCommand("logout", { logoutCommand: " hyprshutdown --vt 2 " }, ""), ["sh", "-c", "hyprshutdown --vt 2"]);
        compare(P.endCommand("logout", {}, "echo"), ["sh", "-c", "echo logout"]);
        compare(P.endCommand("suspend", {}, ""), null);
        compare(P.endCommand("lock", {}, "echo"), null);
    }
}
