.pragma library

// The Calculator's maths: reads an expression like "(1+2)×3" or "200+10%"
// with a small parser of its own (never JavaScript's eval), and formats the
// answer. Knows + − × ÷ (also typed as + - * / x), unary minus, brackets,
// decimals, exponents (1e+21, the way big answers are shown) and a percent
// sign after a number (÷100).
//
// evaluate() gives { ok: true, value } or { ok: false, error }, where error
// is "" while the expression is only unfinished ("3+", "("), so the app
// shows nothing instead of complaining mid-typing.

var OPS = { "+": "+", "-": "-", "−": "-", "*": "*", "×": "*", "x": "*", "X": "*", "/": "/", "÷": "/", "%": "%", "(": "(", ")": ")" };

function tokens(text) {
    const out = [];
    let i = 0;
    while (i < text.length) {
        const c = text[i];
        if (c === " ") {
            i++;
        } else if (/[0-9.]/.test(c)) {
            let j = i;
            while (j < text.length && /[0-9.]/.test(text[j]))
                j++;
            // An exponent, as answers show big and tiny numbers: 1e+21, 1e-7.
            if (text[j] === "e" || text[j] === "E") {
                j++;
                if (/[+\-−]/.test(text[j] ?? ""))
                    j++;
                while (j < text.length && /[0-9]/.test(text[j]))
                    j++;
            }
            out.push({ num: text.slice(i, j).replace("−", "-").toLowerCase() });
            i = j;
        } else if (OPS[c] !== undefined) {
            out.push({ op: OPS[c] });
            i++;
        } else {
            return null;
        }
    }
    return out;
}

function evaluate(text) {
    const ts = tokens(text);
    if (ts === null)
        return { ok: false, error: "Can't read that" };
    let at = 0;
    // Thrown inside the parser: "end" = ran out (unfinished), "bad" = can't read.
    function need() {
        if (at >= ts.length)
            throw "end";
        return ts[at];
    }
    function isOp(o) {
        return at < ts.length && ts[at].op === o;
    }
    function expr() {
        let v = term();
        while (isOp("+") || isOp("-")) {
            const o = ts[at++].op;
            const r = term();
            v = o === "+" ? v + r : v - r;
        }
        return v;
    }
    function term() {
        let v = unary();
        while (isOp("*") || isOp("/")) {
            const o = ts[at++].op;
            const r = unary();
            if (o === "/" && r === 0)
                throw "zero";
            v = o === "*" ? v * r : v / r;
        }
        return v;
    }
    function unary() {
        if (isOp("-")) {
            at++;
            return -unary();
        }
        return postfix();
    }
    function postfix() {
        let v = primary();
        while (isOp("%")) {
            at++;
            v = v / 100;
        }
        return v;
    }
    function primary() {
        const t = need();
        if (t.num !== undefined) {
            at++;
            // "1e" or "1e+" still being typed.
            if (/e[+-]?$/.test(t.num) && at === ts.length)
                throw "end";
            if (!/^(\d+\.?\d*|\.\d+)(e[+-]?\d+)?$/.test(t.num))
                throw "bad";
            return parseFloat(t.num);
        }
        if (t.op === "(") {
            at++;
            const v = expr();
            if (need().op !== ")")
                throw "bad";
            at++;
            return v;
        }
        throw "bad";
    }

    let value;
    try {
        value = expr();
        if (at < ts.length)
            throw "bad";
    } catch (e) {
        if (e === "end")
            return { ok: false, error: "" };
        if (e === "zero")
            return { ok: false, error: "Can't divide by 0" };
        if (e === "bad")
            return { ok: false, error: "Can't read that" };
        throw e;
    }
    if (!isFinite(value))
        return { ok: false, error: isNaN(value) ? "Can't read that" : "Too big" };
    return { ok: true, value: value };
}

// 12 significant digits, float noise and trailing zeros dropped
// (0.1+0.2 → "0.3"); very big or small numbers in exponent form.
function format(n) {
    if (n === 0)
        return "0";
    return String(parseFloat(n.toPrecision(12)));
}

// How an expression is shown: × ÷ − for * / -.
function pretty(text) {
    return text.replace(/\*/g, "×").replace(/\//g, "÷").replace(/-/g, "−");
}
