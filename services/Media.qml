pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "lib/media.js" as M

// The music/video player worth showing: the one picked in the phone's Music
// app while it's open, else whichever is playing, else the first one open
// (so a paused song stays controllable). The bar, media keys and the phone
// all follow it.
Singleton {
    id: root

    readonly property var players: Mpris.players.values.filter(M.real)
    // The D-Bus name the user picked; a player that closes falls back to the
    // automatic choice by itself.
    property string picked: ""
    readonly property var player: players[M.pick(players.map(p => ({ dbusName: p.dbusName, isPlaying: p.isPlaying })), picked)] ?? null

    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string album: player?.trackAlbum ?? ""
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property bool playing: player?.isPlaying ?? false
    // Where the track lives ("file:///…" for local files, "" if unknown).
    readonly property string url: String(player?.metadata?.["xesam:url"] ?? "")
    readonly property real length: player?.lengthSupported ? player.length : 0
    readonly property real position: player?.positionSupported ? player.position : 0
    // False for a player that doesn't say where it is (some streams).
    readonly property bool positionKnown: player?.positionSupported ?? false
    readonly property bool canSeek: (player?.canSeek ?? false) && (player?.positionSupported ?? false)
    readonly property bool canGoNext: player?.canGoNext ?? false
    readonly property bool canGoPrevious: player?.canGoPrevious ?? false
    readonly property bool shuffleSupported: (player?.canControl ?? false) && (player?.shuffleSupported ?? false)
    readonly property bool loopSupported: (player?.canControl ?? false) && (player?.loopSupported ?? false)
    readonly property bool shuffle: player?.shuffle ?? false
    readonly property int loopState: player?.loopState ?? MprisLoopState.None

    // How many screens show the position (each adds 1 while it's up):
    // Quickshell doesn't push position changes, so while any does, it's
    // asked for them four times a second.
    property int positionWatchers: 0
    readonly property bool trackingPosition: positionWatchers > 0

    function pickPlayer(dbusName: string) {
        picked = dbusName;
    }

    function togglePlaying() {
        if (player?.canTogglePlaying)
            player.togglePlaying();
    }

    function next() {
        if (player?.canGoNext)
            player.next();
    }

    function previous() {
        if (player?.canGoPrevious)
            player.previous();
    }

    function seek(seconds: real) {
        if (canSeek)
            player.position = Math.max(0, seconds);
    }

    function toggleShuffle() {
        if (shuffleSupported)
            player.shuffle = !player.shuffle;
    }

    // None → Playlist → Track → None.
    function cycleLoop() {
        if (!loopSupported)
            return;
        player.loopState = loopState === MprisLoopState.None ? MprisLoopState.Playlist
            : loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
    }

    Timer {
        interval: 250
        repeat: true
        running: root.trackingPosition && root.playing
        onTriggered: root.player?.positionChanged()
    }
}
