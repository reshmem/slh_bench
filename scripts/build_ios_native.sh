#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$ROOT_DIR/target/tmp"
MODULE_CACHE="$ROOT_DIR/target/swift-module-cache"

mkdir -p "$TMP_DIR" "$MODULE_CACHE"

env -u RUSTC_WRAPPER CARGO_TARGET_DIR="$ROOT_DIR/target" \
    cargo build --release --target aarch64-apple-ios-sim

cp "$ROOT_DIR/target/aarch64-apple-ios-sim/release/slh_bench" \
    "$ROOT_DIR/ios_bundle/slh_bench.app/slh_bench"

SDK_PATH=$(xcrun --show-sdk-path --sdk iphonesimulator)
TMPDIR="$TMP_DIR" xcrun --sdk iphonesimulator swiftc "$ROOT_DIR/ios_runner/main.swift" \
    -parse-as-library \
    -target arm64-apple-ios17.5-simulator \
    -sdk "$SDK_PATH" \
    -module-cache-path "$MODULE_CACHE" \
    -o "$ROOT_DIR/ios_bundle/slh_bench.app/slh_runner"

codesign --force --sign - "$ROOT_DIR/ios_bundle/slh_bench.app/slh_runner"
codesign --force --sign - "$ROOT_DIR/ios_bundle/slh_bench.app/slh_bench"
codesign --force --sign - "$ROOT_DIR/ios_bundle/slh_bench.app"

echo "Built and signed ios_bundle/slh_bench.app"
