import QtQuick
import QtTest
import "../services/lib/clipboard.js" as Cl

TestCase {
    name: "Clipboard"

    function test_parseList() {
        const out = "12\thello\tworld\n11\t[[ binary data 245 KiB png 1920x1080 ]]\n\nx\tjunk\n9\t[[ binary data 3 KiB jpeg 64x48 ]]\n";
        const l = Cl.parseList(out);
        compare(l.map(i => i.id), ["12", "11", "9"]);
        compare(l[0].text, "hello\tworld");
        compare(l[0].line, "12\thello\tworld");
        compare(l[0].image, null);
        compare(l[1].image, { size: "245 KiB", type: "png", w: 1920, h: 1080 });
        compare(l[2].image.type, "jpeg");
        compare(Cl.parseList(""), []);
    }

    function test_filter() {
        const l = Cl.parseList("3\tHello There\n2\t[[ binary data 1 KiB png 2x2 ]]\n1\tbye\n");
        compare(Cl.filter(l, "").length, 3);
        compare(Cl.filter(l, "hello").map(i => i.id), ["3"]);
        compare(Cl.filter(l, "IMAGE").map(i => i.id), ["2"]);
        compare(Cl.filter(l, "zzz"), []);
    }

    function test_pasteCommand() {
        compare(Cl.pasteCommand("kitty", "0x55aa"), ["hyprctl", "eval",
            'hl.dispatch(hl.dsp.send_shortcut({ mods = "CTRL SHIFT", key = "V", window = "address:0x55aa" }))']);
        compare(Cl.pasteCommand("com.mitchellh.ghostty", "0x1")[2].indexOf('"CTRL SHIFT"') !== -1, true);
        compare(Cl.pasteCommand("zen", "0x1")[2].indexOf('mods = "CTRL",') !== -1, true);
        compare(Cl.pasteCommand("zen", "0x1; os.exit()"), []);
        compare(Cl.pasteCommand("zen", ""), []);
        verify(!Cl.isTerminal("kittyish"));
    }

    function test_pasteTarget() {
        compare(Cl.pasteTarget("0xa", ["0xa", "0xb"]), "0xa");
        compare(Cl.pasteTarget("0xc", ["0xa"]), "");
        compare(Cl.pasteTarget("", ["0xa"]), "");
    }

    function test_watchers() {
        compare(Cl.WATCHERS, [
            ["setpriv", "--pdeathsig", "TERM", "--", "wl-paste", "--watch", "cliphist", "store"],
            ["setpriv", "--pdeathsig", "TERM", "--", "wl-clip-persist", "--clipboard", "regular"]
        ]);
    }

    function test_thumbPath() {
        const l = Cl.parseList("7\t[[ binary data 1 KiB png 2x2 ]]\n6\ttext\n");
        compare(Cl.thumbPath("/c", l[0]), "/c/7.png");
        compare(Cl.thumbPath("/c", l[1]), "");
    }
}
