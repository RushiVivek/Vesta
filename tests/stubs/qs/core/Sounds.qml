pragma Singleton
import QtQuick

// Records the names asked to play instead of playing them.
QtObject {
    property var played: []
    // The gap each call asked for (undefined = the default).
    property var cooldowns: []

    function play(name, cooldownMs) {
        played = played.concat([name]);
        cooldowns = cooldowns.concat([cooldownMs]);
    }
}
