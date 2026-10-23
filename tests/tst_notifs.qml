import QtQuick
import QtTest
import "../services/lib/notifs.js" as N

TestCase {
    name: "Notifs"

    function entry(id) {
        return { id: id, appName: "App", appIcon: "", image: "", summary: "s" + id, body: "", urgency: 1, time: id };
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
        compare(N.entryOf({ id: 1, appName: "Foo", summary: "" }, 5).summary, "Foo");
        compare(N.entryOf({ id: 1, appName: "Foo", summary: "" }, 5).time, 5);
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
        compare(N.removeEntry([entry(1), entry(2)], 1).map(e => e.id), [2]);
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
        compare(N.canInvoke([], 7), false);
        compare(N.canInvoke([7], 7), true);
    }
}
