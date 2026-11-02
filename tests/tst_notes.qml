import QtQuick
import QtTest
import "../services/lib/notes.js" as N

TestCase {
    name: "Notes"

    function test_titles() {
        compare(N.titleOf("\n\n## Shopping list  \nmilk\neggs"), "Shopping list");
        compare(N.titleOf("   \n"), "New note");
        compare(N.titleOf("#\n"), "New note");
        compare(N.titleOf("x".repeat(100)).length, 60);
        compare(N.previewOf("# Title\n\nmilk\neggs"), "milk");
        compare(N.previewOf("Only"), "");
        compare(N.previewOf("T\n" + "y".repeat(100)).length, 80);
    }

    function test_newName() {
        const d = new Date(2026, 10, 3, 14, 5, 9);
        compare(N.newName(d, []), "2026-11-03 14-05-09.md");
        compare(N.newName(d, ["2026-11-03 14-05-09.md"]), "2026-11-03 14-05-09-2.md");
        compare(N.newName(d, ["2026-11-03 14-05-09.md", "2026-11-03 14-05-09-2.md"]), "2026-11-03 14-05-09-3.md");
    }

    function test_parseListing() {
        const out = "/n/a.md\t100\0A\nx\0/n/b.md\t200\0B\0";
        compare(N.parseListing(out).map(n => n.path), ["/n/b.md", "/n/a.md"]);
        compare(N.parseListing(out)[1], { path: "/n/a.md", mtime: 100, head: "A\nx" });
        compare(N.parseListing(""), []);
        compare(N.parseListing("/n/c.md\tnope\0C\0")[0].mtime, 0);
    }

    function test_saveTarget() {
        compare(N.saveTarget("/n/new.md", "/n/old.md"), "/n/old.md");
        compare(N.saveTarget("/n/a.md", ""), "");
    }

    function test_isNotePath() {
        const dir = "/home/u/.local/share/vesta/notes";
        verify(N.isNotePath(dir + "/2026-11-03 14-05-09.md", dir));
        verify(!N.isNotePath(dir + "/sub/a.md", dir));
        verify(!N.isNotePath(dir + "/../x.md", dir));
        verify(!N.isNotePath(dir + "/a.txt", dir));
        verify(!N.isNotePath(dir + "/.md", dir));
        verify(!N.isNotePath("/etc/passwd", dir));
        verify(!N.isNotePath(dir + "/a\nb.md", dir));
        verify(!N.isNotePath(dir + "x/a.md", dir));
    }

    function test_expandDir() {
        compare(N.expandDir("", "/home/u"), "/home/u/.local/share/vesta/notes");
        compare(N.expandDir("~/Notes/", "/home/u"), "/home/u/Notes");
        compare(N.expandDir("/srv/notes", "/home/u"), "/srv/notes");
        compare(N.expandDir("  ", "/home/u"), "/home/u/.local/share/vesta/notes");
    }

    function test_removeOnLeave() {
        // Only a note known to be empty goes: one read (or just made) and
        // left blank. One still loading, or unreadable, is never removed.
        compare(N.removeOnLeave("", true), true);
        compare(N.removeOnLeave("  \n ", true), true);
        compare(N.removeOnLeave("", false), false);
        compare(N.removeOnLeave("text", true), false);
    }
}
