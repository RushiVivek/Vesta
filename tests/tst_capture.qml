import QtQuick
import QtTest
import "../services/lib/capture.js" as Ca

TestCase {
    name: "Capture"

    function test_fileName() {
        const d = new Date(2026, 10, 3, 14, 5, 9);
        compare(Ca.fileName("Screenshot", "png", d, []), "Screenshot_2026-11-03_14-05-09.png");
        compare(Ca.fileName("Recording", "mp4", d, ["Recording_2026-11-03_14-05-09.mp4"]), "Recording_2026-11-03_14-05-09-2.mp4");
    }

    function test_windowRects() {
        const wins = [{ x: 10, y: 20, w: 300, h: 200, title: "a\nb", workspace: 1 },
                      { x: 0, y: 0, w: 5, h: 5, title: "hidden", workspace: 4 }];
        compare(Ca.windowRects(wins, [1, 2]), "10,20 300x200 a b\n");
    }

    function test_recorderArgs() {
        compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", false, true),
            ["gpu-screen-recorder", "-w", "DP-1", "-f", "60", "-c", "mp4", "-a", "default_output", "-o", "/v/r.mp4"]);
        compare(Ca.recorderArgs("region", "800x600+10+20", "/v/r.mp4", true, true),
            ["gpu-screen-recorder", "-w", "region", "-region", "800x600+10+20", "-f", "60", "-c", "mp4", "-a", "default_output|default_input", "-o", "/v/r.mp4"]);
        compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", true, false).indexOf("default_input"), 8);
        compare(Ca.recorderArgs("DP-1", "", "/v/r.mp4", false, false).indexOf("-a"), -1);
    }

    function test_slurp() {
        // slurp reads boxes from a piped stdin until it closes: never leave it open.
        compare(Ca.slurpRegion(""), ["sh", "-c", 'exec slurp -d "$@" </dev/null', "sh"]);
        compare(Ca.slurpRegion("%wx%h+%x+%y"), ["sh", "-c", 'exec slurp -d "$@" </dev/null', "sh", "-f", "%wx%h+%x+%y"]);
        compare(Ca.slurpWindow("1,2 3x4 a\n"), ["sh", "-c", 'printf "%s" "$1" | slurp -r', "sh", "1,2 3x4 a\n"]);
    }

    function test_elapsed() {
        compare(Ca.elapsed(7000), "0:07");
        compare(Ca.elapsed(750000), "12:30");
        compare(Ca.elapsed(3723000), "1:02:03");
        compare(Ca.elapsed(-5), "0:00");
    }

    function test_parseGallery() {
        const out = "100.5\t/s/a b.png\0" + "300\t/r/it's $x.mp4\0" + "200\t/s/new\nline.webp\0" + "junk\0";
        const g = Ca.parseGallery(out, 300);
        compare(g.map(i => i.path), ["/r/it's $x.mp4", "/s/new\nline.webp", "/s/a b.png"]);
        compare(g[0].video, true);
        compare(g[2].mtime, 100.5);
        compare(Ca.parseGallery(out, 1).length, 1);
        compare(Ca.parseGallery("", 300), []);
    }
}
