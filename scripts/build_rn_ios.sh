#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IOS_OUT_DIR="$ROOT_DIR/slh_bench_rn/ios/RustBench"

mkdir -p "$IOS_OUT_DIR"

env -u RUSTC_WRAPPER CARGO_TARGET_DIR="$ROOT_DIR/target" \
    cargo build --release -p slh_bench_ffi --target aarch64-apple-ios

env -u RUSTC_WRAPPER CARGO_TARGET_DIR="$ROOT_DIR/target" \
    cargo build --release -p slh_bench_ffi --target aarch64-apple-ios-sim

DEVICE_LIB="$ROOT_DIR/target/aarch64-apple-ios/release/libslh_bench_ffi.a"
SIM_LIB="$ROOT_DIR/target/aarch64-apple-ios-sim/release/libslh_bench_ffi.a"

rm -rf "$IOS_OUT_DIR/SlhBenchRust.xcframework"
xcodebuild -create-xcframework \
    -library "$DEVICE_LIB" -headers "$ROOT_DIR/slh_bench_ffi/include" \
    -library "$SIM_LIB" -headers "$ROOT_DIR/slh_bench_ffi/include" \
    -output "$IOS_OUT_DIR/SlhBenchRust.xcframework"

cp "$ROOT_DIR/slh_bench_ffi/include/slh_bench_ffi.h" "$IOS_OUT_DIR/slh_bench_ffi.h"

echo "Created $IOS_OUT_DIR/SlhBenchRust.xcframework"
