#!/usr/bin/env bash
set -euo pipefail

APP_BUNDLE="ios_bundle/slh_bench.app"
DEVICE_NAME="${IOS_SIM_DEVICE:-iPhone 16e}"

BOOTED_DEVICE="$(xcrun simctl list devices | awk -F'[()]' '/Booted/ {print $2; exit}')"
if [[ -z "$BOOTED_DEVICE" ]]; then
    xcrun simctl boot "$DEVICE_NAME"
fi

xcrun simctl install booted "$APP_BUNDLE"
xcrun simctl launch booted com.example.slh-bench

echo "Launched slh_bench on iOS simulator"
