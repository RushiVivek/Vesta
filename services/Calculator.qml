pragma Singleton

import QtQuick
import Quickshell
import "lib/calc.js" as C

// The Calculator's state: what's typed (`expr`) and this session's answers
// (`history`, newest first, at most 50). Kept here, not in the app, so
// pinning the phone (which rebuilds the app) loses nothing.
Singleton {
    id: root

    property string expr: ""
    // [{ expr, result }]
    property var history: []

    // What the expression comes to right now (see calc.js evaluate).
    readonly property var result: C.evaluate(expr)

    // One key: "0"–"9", ".", "+", "−", "×", "÷", "(", ")", "%", "C" (clear),
    // "⌫" (back) or "=".
    function press(key: string) {
        if (key === "C") {
            expr = "";
        } else if (key === "⌫") {
            expr = expr.slice(0, -1);
        } else if (key === "=") {
            if (!result.ok)
                return;
            const answer = C.format(result.value);
            if (answer !== expr)
                history = [{ expr: expr, result: answer }].concat(history).slice(0, 50);
            expr = answer;
        } else {
            expr += key;
        }
    }

    // Puts an earlier expression back to change it.
    function reuse(i: int) {
        if (i >= 0 && i < history.length)
            expr = history[i].expr;
    }
}
