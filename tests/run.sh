#!/bin/sh
# Game rules (node) and key handling + screenshots (Qt 5 qmltestrunner).
set -e
cd "$(dirname "$0")/.."
node tests/logic.test.js
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software qmltestrunner -input tests
