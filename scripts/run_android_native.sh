#!/usr/bin/env bash
set -euo pipefail

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found. Install Android platform-tools and ensure adb is on PATH." >&2
    exit 1
fi

DEVICE_SERIAL="${ANDROID_SERIAL:-}"
if [[ -z "$DEVICE_SERIAL" ]]; then
    DEVICE_SERIAL="$(adb devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
fi

if [[ -z "$DEVICE_SERIAL" ]]; then
    echo "No adb devices found. Start an emulator or connect a device." >&2
    exit 1
fi

adb -s "$DEVICE_SERIAL" shell am start -n com.example.slh_bench/.MainActivity

echo "Launched slh_bench on $DEVICE_SERIAL"
