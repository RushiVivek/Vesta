import QtQuick
import QtTest
import "../services/lib/lyrics.js" as L

TestCase {
    name: "Lyrics"

    function test_fileFromUrl() {
        compare(L.fileFromUrl("file:///home/u/Music/5%20Seconds%20Of%20Summer/a%23b%25.flac"), "/home/u/Music/5 Seconds Of Summer/a#b%.flac");
        compare(L.fileFromUrl("file:///home/u/M%C3%BAsica/x.flac"), "/home/u/Música/x.flac");
        compare(L.fileFromUrl("https://example.com/a.mp3"), "");
        compare(L.fileFromUrl("file:///bad%E0%A4"), "");
        compare(L.fileFromUrl(""), "");
        // Only absolute local paths: never a host, an option or another URL.
        compare(L.fileFromUrl("file://https://evil.example/x"), "");
        compare(L.fileFromUrl("file://-i"), "");
        compare(L.fileFromUrl("file://host/home/u/a.flac"), "");
        compare(L.fileFromUrl("file://localhost/home/u/a.flac"), "/home/u/a.flac");
    }

    function test_lrcPathFor() {
        compare(L.lrcPathFor("/a/b.c/song.flac"), "/a/b.c/song.lrc");
        compare(L.lrcPathFor("/a/song"), "/a/song.lrc");
        compare(L.lrcPathFor(""), "");
    }

    function test_fromTags() {
        const j = t => JSON.stringify({ format: { tags: t } });
        compare(L.fromTags(j({ LYRICS: "plain", SYNCEDLYRICS: "[00:01.00] s" })), "[00:01.00] s");
        compare(L.fromTags(j({ lyrics: "plain" })), "plain");
        compare(L.fromTags(j({ "LYRICS-eng": "[00:02.00] e" })), "[00:02.00] e");
        compare(L.fromTags(j({ UNSYNCEDLYRICS: "u" })), "u");
        compare(L.fromTags(j({ TITLE: "x" })), "");
        compare(L.fromTags(JSON.stringify({ format: {} })), "");
        compare(L.fromTags("not json"), "");
    }

    function test_parseLrc() {
        const r = L.parseLrc("[00:06.19] Don't cry\n[00:10.36] Who'll catch");
        compare(r.synced, true);
        compare(r.lines, [{ t: 6.19, text: "Don't cry" }, { t: 10.36, text: "Who'll catch" }]);
        const p = L.parseLrc("one\n\ntwo");
        compare(p.synced, false);
        compare(p.lines.map(l => l.text), ["one", "", "two"]);
        compare(p.lines[0].t, -1);
    }

    function test_parseLrcOdd() {
        const r = L.parseLrc("[ar:Sia]\n[offset:+500]\n[00:20.00][00:01.00]chorus\n[00:05]no hundredths\n[00:07.123]ms\n[00:09.00]\n");
        compare(r.lines.map(l => l.text), ["chorus", "no hundredths", "ms", "", "chorus"]);
        fuzzyCompare(r.lines[0].t, 0.5, 1e-9);
        fuzzyCompare(r.lines[2].t, 6.623, 1e-9);
        compare(L.parseLrc("[offset:+5000]\n[00:01.00]x").lines[0].t, 0);
        compare(L.parseLrc("\r\n[01:02:50]x\r\n").lines[0].t, 62.5);
    }

    function test_lineAt() {
        const ls = L.parseLrc("[00:01.00]a\n[00:03.00]b").lines;
        compare(L.lineAt(ls, 0.5), -1);
        compare(L.lineAt(ls, 1), 0);
        compare(L.lineAt(ls, 99), 1);
        compare(L.lineAt(L.parseLrc("plain").lines, 5), -1);
        compare(L.lineAt([], 5), -1);
    }

    function test_lrclib() {
        compare(L.lrclibUrl("Sia", "Snow Man", "", 165.4), "https://lrclib.net/api/get?artist_name=Sia&track_name=Snow%20Man&duration=165");
        compare(L.lrclibUrl("A&B", "x", "Al", 0), "https://lrclib.net/api/get?artist_name=A%26B&track_name=x&album_name=Al");
        compare(L.lrclibUrl("", "x", "", 1), "");
        compare(L.fromLrclib(JSON.stringify({ syncedLyrics: "[00:01.00]a", plainLyrics: "a" })), "[00:01.00]a");
        compare(L.fromLrclib(JSON.stringify({ syncedLyrics: null, plainLyrics: "a" })), "a");
        compare(L.fromLrclib("<html>"), "");
    }

    function test_lrclibReply() {
        // curl -sS -w "\n%{http_code}": body, then the status on its own line.
        compare(L.lrclibReply(JSON.stringify({ plainLyrics: "a" }) + "\n200"), { remember: true, text: "a" });
        compare(L.lrclibReply('{"name":"TrackNotFound","statusCode":404}\n404'), { remember: true, text: "" });
        compare(L.lrclibReply('{"name":"ServerOverloaded","statusCode":503}\n503'), { remember: false, text: "" });
        compare(L.lrclibReply(""), { remember: false, text: "" });
    }

    function test_parseWords() {
        const r = L.parseLrc("[offset:+500]\n[00:01.00]<00:01.00>Don't <00:01.50>cry <00:02.10>snowman\n[00:03.00]Hey <00:03.50>you\n[00:05.00]plain line");
        compare(r.words, true);
        compare(r.lines[0].text, "Don't cry snowman");
        compare(r.lines[0].words.map(w => w.text), ["Don't ", "cry ", "snowman"]);
        fuzzyCompare(r.lines[0].words[1].t, 1.0, 1e-9);
        compare(r.lines[1].words.map(w => w.text), ["Hey ", "you"]);
        fuzzyCompare(r.lines[1].words[0].t, 2.5, 1e-9);
        compare(r.lines[2].words, undefined);
        compare(L.parseLrc("[00:01.00]a").words, false);
    }

    function test_rank() {
        compare(L.rank(""), 0);
        compare(L.rank("just words"), 1);
        compare(L.rank("[00:01.00]a"), 2);
        compare(L.rank("[00:01.00]<00:01.00>a <00:01.40>b"), 3);
    }

    function test_cacheText() {
        const day = 24 * 3600 * 1000, now = 100 * day;
        compare(L.cacheText(L.cacheEntry("[00:01.00]a", 0), now), "[00:01.00]a");   // found: kept
        compare(L.cacheText(L.cacheEntry("", now - day), now), "");                  // none, recent
        compare(L.cacheText(L.cacheEntry("", now - 8 * day), now), null);            // none, stale: ask again
        compare(L.cacheText('{"text":""}', now), null);                               // older format
        compare(L.cacheText('{"text":"x"}', now), "x");
        compare(L.cacheText("junk", now), null);
    }

    function test_karaoke() {
        const ws = [{ t: 1, text: "a<b " }, { t: 2, text: "c&d" }];
        compare(L.karaoke(ws, 1.5, "#fff", "#888"), '<font color="#fff">a&lt;b </font><font color="#888">c&amp;d</font>');
        compare(L.karaoke(ws, 0.5, "#fff", "#888"), '<font color="#888">a&lt;b c&amp;d</font>');
        compare(L.karaoke(ws, 9, "#fff", "#888"), '<font color="#fff">a&lt;b c&amp;d</font>');
    }

    function test_follows() {
        // After you scroll the lyrics yourself, they wait 4 s before
        // following the song again.
        compare(L.follows(0, 10000), true);
        compare(L.follows(8000, 10000), false);
        compare(L.follows(6000, 10000), true);
    }

    function test_timed() {
        // Synced lyrics need a player that reports where it is.
        compare(L.timed(true, true), true);
        compare(L.timed(true, false), false);
        compare(L.timed(false, true), false);
    }

    function test_trackKey() {
        compare(L.trackKey(" Sia ", "Snowman", ""), L.trackKey("sia", "snowman", ""));
        verify(L.trackKey("a", "b", "") !== L.trackKey("a", "b", "c"));
    }
}
