#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SDK_DIR="${ANDROID_HOME:-$HOME/Library/Android/sdk}"

if [[ ! -d "$SDK_DIR" ]]; then
    echo "Android SDK not found at $SDK_DIR. Set ANDROID_HOME or ANDROID_SDK_ROOT." >&2
    exit 1
fi

export ANDROID_HOME="$SDK_DIR"
export ANDROID_SDK_ROOT="$SDK_DIR"

cd "$ROOT_DIR/slh_bench_rn"
npm run android
