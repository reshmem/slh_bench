#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JDK17_HOME="/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home"

if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
    echo "ANDROID_NDK_HOME is not set. Point it at your installed NDK directory." >&2
    exit 1
fi

if [[ -d "$JDK17_HOME" ]]; then
    export JAVA_HOME="$JDK17_HOME"
fi

"$ROOT_DIR/scripts/build_android_binary.sh" arm64-v8a

(cd "$ROOT_DIR/android_runner" && ./gradlew installDebug)

echo "Built and installed android_runner"
