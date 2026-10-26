import QtQuick
import QtTest
import "../services/lib/notifs.js" as N

TestCase {
    name: "Notifs"

    function entry(id) {
        return { id: id, key: "k" + id, appName: "App", appIcon: "", image: "", summary: "s" + id, body: "", urgency: 1, time: id };
    }

    function test_timeoutDefault() {
        compare(N.timeoutMs(-1, false), 5000);
    }

    function test_timeoutApp() {
        compare(N.timeoutMs(3, false), 3000);
    }

    function test_timeoutNever() {
        compare(N.timeoutMs(0, false), 0);
        compare(N.timeoutMs(3, true), 0);
    }

    function test_summaryFallback() {
        compare(N.entryOf({ id: 1, appName: "Foo", summary: "" }, 5, "s").summary, "Foo");
        compare(N.entryOf({ id: 1, appName: "Foo", summary: "" }, 5, "s").time, 5);
    }

    function test_addNewestFirstAndTrim() {
        let history = [];
        for (let i = 1; i <= 101; i++)
            history = N.addEntry(history, entry(i));
        compare(history.length, 100);
        compare(history[0].id, 101);
        compare(history[99].id, 2);
    }

    function test_remove() {
        compare(N.removeEntry([entry(1), entry(2)], "k1").map(e => e.id), [2]);
    }

    function test_loadGarbage() {
        compare(N.load("x"), []);
        compare(N.load(""), []);
        compare(N.load("{}"), []);
        compare(N.load('[{"id":"a"}]'), []);
    }

    function test_loadTrims() {
        const many = [];
        for (let i = 0; i < 150; i++)
            many.push(entry(i));
        compare(N.load(JSON.stringify(many)).length, 100);
    }

    function test_dndLetsCriticalThrough() {
        compare(N.showPopup(true, true), true);
        compare(N.showPopup(true, false), false);
        compare(N.showPopup(false, false), true);
    }

    function test_actionAfterRestart() {
        compare(N.canInvoke([], "s-7"), false);
        compare(N.canInvoke(["s-7"], "s-7"), true);
    }

    // Ids restart at 1 every time the server starts, so the key that ties
    // an entry to its notification must include the session.
    function test_keysDifferAcrossSessions() {
        const a = N.entryOf({ id: 3, summary: "x" }, 1, "s1");
        const b = N.entryOf({ id: 3, summary: "x" }, 2, "s2");
        verify(a.key !== b.key);
        compare(a.key, N.keyOf("s1", 3));
    }

    function test_removeByKeyKeepsSameIdFromOtherSession() {
        const a = N.entryOf({ id: 3, summary: "old" }, 1, "s1");
        const b = N.entryOf({ id: 3, summary: "new" }, 2, "s2");
        compare(N.removeEntry([b, a], a.key).map(e => e.summary), ["new"]);
    }

    function test_oldEntryCannotInvokeNewNotification() {
        const old = N.entryOf({ id: 3, summary: "old" }, 1, "s1");
        compare(N.canInvoke([N.keyOf("s2", 3)], old.key), false);
    }

    function test_loadGivesLegacyEntriesAKey() {
        const loaded = N.load('[{"id":3,"summary":"x","time":5}]');
        compare(loaded.length, 1);
        verify(loaded[0].key !== undefined && loaded[0].key !== N.keyOf("", 3));
    }

    // Image-data notifications hand over a temporary image:// handle that
    // dies with the notification; only real files are worth saving.
    function test_onlyFileImagesSaved() {
        compare(N.entryOf({ id: 1, summary: "x", image: "image://qsimage/1/2" }, 1, "s").image, "");
        compare(N.entryOf({ id: 1, summary: "x", image: "/tmp/a.png" }, 1, "s").image, "/tmp/a.png");
        compare(N.entryOf({ id: 1, summary: "x", image: "file:///tmp/a.png" }, 1, "s").image, "file:///tmp/a.png");
    }

    // Left click runs the default action and nothing else: an app's first
    // action can be "Delete" or "Decline".
    function test_defaultActionOnly() {
        compare(N.defaultAction([{ identifier: "delete" }, { identifier: "default" }]).identifier, "default");
        compare(N.defaultAction([{ identifier: "delete" }]), null);
        compare(N.defaultAction([]), null);
    }

    function test_timeoutDefaultArg() {
        compare(N.timeoutMs(-1, false, 8000), 8000);
    }

    function test_appsSeen() {
        compare(N.appsSeen([{ appName: "b" }, { appName: "a" }, { appName: "" }, { appName: "b" }, {}]), ["a", "b"]);
    }
}
