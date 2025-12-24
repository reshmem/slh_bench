#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IOS_DIR="$ROOT_DIR/slh_bench_rn/ios"

if ! command -v pod >/dev/null 2>&1; then
    echo "CocoaPods (pod) not found. Install it first: brew install cocoapods" >&2
    exit 1
fi

cd "$IOS_DIR"
pod install

cd "$ROOT_DIR/slh_bench_rn"
npm run ios -- --terminal "Terminal.app"
