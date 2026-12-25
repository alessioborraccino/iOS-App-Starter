#!/bin/bash
set -euo pipefail

xcodebuild -version
device=$(xcrun simctl create "PR Tests" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro com.apple.CoreSimulator.SimRuntime.iOS-27-2)
xcrun simctl boot "$device"
echo "DESTINATION=platform=iOS Simulator,id=$device" >> "$GITHUB_ENV"
