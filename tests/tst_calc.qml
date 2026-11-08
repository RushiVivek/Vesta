import QtQuick
import QtTest
import "../services/lib/calc.js" as C

TestCase {
    name: "Calc"

    function test_basics() {
        compare(C.evaluate("1+2*3").value, 7);
        compare(C.evaluate("(1+2)×3").value, 9);
        compare(C.evaluate("10÷4").value, 2.5);
        compare(C.evaluate("−3+5").value, 2);
        compare(C.evaluate("2*-3").value, -6);
        compare(C.evaluate(".5+1").value, 1.5);
        compare(C.evaluate("50%").value, 0.5);
        compare(C.evaluate("200+10%").value, 200.1);
        compare(C.evaluate(" 7 x 6 ").value, 42);
    }

    function test_format() {
        compare(C.format(C.evaluate("0.1+0.2").value), "0.3");
        compare(C.format(1 / 3), "0.333333333333");
        compare(C.format(1e21), "1e+21");
        compare(C.format(-0), "0");
        compare(C.pretty("2*3-1/4"), "2×3−1÷4");
    }

    function test_exponent() {
        compare(C.evaluate("1e+21*2").value, 2e21);
        compare(C.evaluate("1e-7+1").value, 1.0000001);
        compare(C.evaluate("2.5e3").value, 2500);
        compare(C.evaluate(C.format(1e21) + "+1").ok, true);
        compare(C.evaluate("1e").error, "");
        compare(C.evaluate("1e+").error, "");
        compare(C.evaluate("e5").ok, false);
    }

    function test_errors() {
        compare(C.evaluate("3+").error, "");
        compare(C.evaluate("(").error, "");
        compare(C.evaluate("").error, "");
        compare(C.evaluate("1/0").error, "Can't divide by 0");
        compare(C.evaluate("0/0").error, "Can't divide by 0");
        compare(C.evaluate("9".repeat(400)).error, "Too big");
        compare(C.evaluate("2(3)").ok, false);
        compare(C.evaluate("2(3)").error, "Can't read that");
        compare(C.evaluate("()").ok, false);
        compare(C.evaluate("50%%").value, 0.005);
        compare(C.evaluate("5--2").value, 7);
        compare(C.evaluate("1+a").error, "Can't read that");
        compare(C.evaluate(".").ok, false);
    }
}
