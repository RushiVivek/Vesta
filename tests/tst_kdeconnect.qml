import QtQuick
import QtTest
import "../services/lib/kdeconnect.js" as K

TestCase {
    name: "KdeConnect"

    function test_parseDevices() {
        compare(K.parseDevices("ad646aecbe89415e83a6d8abb1c27ec5 Galaxy A34 5G\n\n"), [{ id: "ad646aecbe89415e83a6d8abb1c27ec5", name: "Galaxy A34 5G" }]);
        compare(K.parseDevices("_1a2b3c4d_5e6f_7a8b Pixel\nabcdef0123456789 Tab S9\n").map(d => d.name), ["Pixel", "Tab S9"]);
        compare(K.parseDevices("0 devices found\n"), []);
        compare(K.parseDevices("ad646aecbe89415e83a6d8abb1c27ec5\n"), []);
        compare(K.parseDevices(""), []);
    }

    function test_parseBattery() {
        compare(K.parseBattery("i 18\nb false\n"), { charge: 18, charging: false });
        compare(K.parseBattery("i 100\nb true"), { charge: 100, charging: true });
        compare(K.parseBattery("i -1\nb false"), null);
        compare(K.parseBattery("Failed to get property charge"), null);
        compare(K.parseBattery(""), null);
    }
}
