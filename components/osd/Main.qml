import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Volume, mic, brightness, lock-key and media popups, driven by keybinds:
//   qs -c vesta ipc call osd volumeUp
Scope {
    Osd {
        id: osd
    }

    // Lock keys toggle in Hyprland before we can read them, so the popup
    // waits for the refreshed state instead of showing the old one.
    property string waitingFor: ""
    Connections {
        target: LockKeys
        function onRefreshed() {
            if (waitingFor !== "")
                osd.show(waitingFor);
            waitingFor = "";
        }
    }

    function media(action: string) {
        osd.mediaAction = action;
        osd.show("media");
    }

    IpcHandler {
        target: "osd"

        function volumeUp(): void {
            Audio.setVolume(Audio.volume + 0.05);
            osd.show("volume");
        }
        function volumeDown(): void {
            Audio.setVolume(Audio.volume - 0.05);
            osd.show("volume");
        }
        function volumeMute(): void {
            Audio.toggleMute();
            osd.show("volume");
        }
        function micMute(): void {
            Audio.toggleMicMute();
            osd.show("mic");
        }
        function brightnessUp(): void {
            Brightness.step(0.05);
            osd.show("brightness");
        }
        function brightnessDown(): void {
            Brightness.step(-0.05);
            osd.show("brightness");
        }
        function capsLock(): void {
            waitingFor = "caps";
            LockKeys.refresh();
        }
        function numLock(): void {
            waitingFor = "num";
            LockKeys.refresh();
        }
        function playPause(): void {
            Media.togglePlaying();
            media("playPause");
        }
        function next(): void {
            Media.next();
            media("next");
        }
        function previous(): void {
            Media.previous();
            media("previous");
        }
        function stop(): void {
            Media.player?.stop();
            media("stop");
        }
    }
}
