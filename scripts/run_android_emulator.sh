#!/usr/bin/env bash
set -euo pipefail

ABI_OVERRIDE="${1:-}"

if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
    echo "ANDROID_NDK_HOME is not set. Point it at your installed NDK directory." >&2
    exit 1
fi

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found. Install Android platform-tools and ensure adb is on PATH." >&2
    exit 1
fi

if [[ -z "${JAVA_HOME:-}" || ! -x "${JAVA_HOME:-}/bin/java" ]]; then
    JAVA_HOME_CANDIDATE=""
    JAVA_HOME_CANDIDATE="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
    if [[ -z "$JAVA_HOME_CANDIDATE" ]]; then
        JAVA_HOME_CANDIDATE="$(/usr/libexec/java_home 2>/dev/null || true)"
    fi
    if [[ -z "$JAVA_HOME_CANDIDATE" ]]; then
        for jbr_path in \
            "/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
            "/Applications/Android Studio.app/Contents/jre/Contents/Home" \
            "$HOME/Applications/Android Studio.app/Contents/jbr/Contents/Home" \
            "$HOME/Applications/Android Studio.app/Contents/jre/Contents/Home"
        do
            if [[ -x "$jbr_path/bin/java" ]]; then
                JAVA_HOME_CANDIDATE="$jbr_path"
                break
            fi
        done
    fi
    if [[ -z "$JAVA_HOME_CANDIDATE" ]]; then
        echo "Java runtime not found. Install JDK 17 (Temurin) or set JAVA_HOME, then retry." >&2
        exit 1
    fi
    export JAVA_HOME="$JAVA_HOME_CANDIDATE"
    export PATH="$JAVA_HOME/bin:$PATH"
fi

if [[ ! -x "./android_runner/gradlew" ]]; then
    echo "Gradle wrapper not found at ./android_runner/gradlew" >&2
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

DEVICE_ABI="$(adb -s "$DEVICE_SERIAL" shell getprop ro.product.cpu.abi | tr -d '\r')"

ABI="${ABI_OVERRIDE:-arm64-v8a}"
if [[ "$ABI" != "arm64-v8a" ]]; then
    echo "This script is locked to arm64-v8a. Remove the override or pass arm64-v8a." >&2
    exit 1
fi

if [[ "$DEVICE_ABI" != "arm64-v8a" ]]; then
    echo "Connected device ABI is '$DEVICE_ABI', but this run is locked to arm64-v8a." >&2
    echo "Start an arm64 emulator or connect an arm64 device, then retry." >&2
    exit 1
fi

echo "Using adb device: $DEVICE_SERIAL"
echo "Building for ABI: $ABI"

./scripts/build_android_binary.sh "$ABI"

(cd android_runner && ./gradlew installDebug)

adb -s "$DEVICE_SERIAL" shell am start -n com.example.slh_bench/.MainActivity

echo "Launched slh_bench on $DEVICE_SERIAL"
