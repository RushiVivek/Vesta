#!/usr/bin/env bash
# Runs every unit test. QML tests cover the pure logic in core/lib;
# shell tests cover the installer.
set -euo pipefail
cd "$(dirname "$0")/.."

# /usr/bin/qmltestrunner prints nothing on this system; call Qt's runner directly.
# File reads via XMLHttpRequest are off by default in Qt 6; tests load palettes that way.
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import tests/stubs -input tests/ -o -,txt

for t in tests/*_test.sh; do
    [[ -e "$t" ]] || continue
    bash "$t"
done
