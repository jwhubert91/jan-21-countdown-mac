#!/bin/sh
set -eu
cd "$(dirname "$0")"
app="January 21 Countdown.app"
mkdir -p .build/cache "$app/Contents/MacOS"
swiftc -O -target "$(uname -m)-apple-macosx13.0" -module-cache-path .build/cache \
    Countdown.swift Revenue.swift RevenueForm.swift ClockFace.swift main.swift -o .build/Countdown
cp Info.plist "$app/Contents/"
cp .build/Countdown "$app/Contents/MacOS/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
