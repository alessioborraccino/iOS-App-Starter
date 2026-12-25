#!/bin/bash
set -euo pipefail

xcodebuild -version
if ! xcrun simctl list runtimes available | grep -F 'com.apple.CoreSimulator.SimRuntime.iOS-27-3'; then
    xcodebuild -downloadPlatform iOS -buildVersion 27.3 -architectureVariant arm64
fi

device=$(xcrun simctl create "PR Tests" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro com.apple.CoreSimulator.SimRuntime.iOS-27-3)
echo "DESTINATION=platform=iOS Simulator,id=$device" >> "$GITHUB_ENV"
