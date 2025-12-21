#!/usr/bin/env bash
set -euo pipefail

ABI="arm64-v8a"
API_LEVEL="${API_LEVEL:-28}"

if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
    echo "ANDROID_NDK_HOME is not set. Point it at your installed NDK directory." >&2
    exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLCHAIN_DIR="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt"
HOST_OS="$(uname -s)"
HOST_ARCH="$(uname -m)"
HOST_OS_LC="$(printf '%s' "$HOST_OS" | tr '[:upper:]' '[:lower:]')"
FALLBACK_HOST_TAG=""

case "$HOST_OS_LC" in
    darwin)
        if [[ "$HOST_ARCH" == "arm64" ]]; then
            HOST_TAG="darwin-arm64"
            FALLBACK_HOST_TAG="darwin-x86_64"
        else
            HOST_TAG="darwin-x86_64"
        fi
        ;;
    linux)
        HOST_TAG="linux-x86_64"
        ;;
    *)
        echo "Unsupported host OS: $HOST_OS" >&2
        exit 1
        ;;
esac

PREBUILT_DIR="$TOOLCHAIN_DIR/$HOST_TAG/bin"
if [[ ! -d "$PREBUILT_DIR" ]]; then
    if [[ -n "$FALLBACK_HOST_TAG" ]]; then
        PREBUILT_DIR="$TOOLCHAIN_DIR/$FALLBACK_HOST_TAG/bin"
        if [[ -d "$PREBUILT_DIR" ]]; then
            echo "Falling back to $FALLBACK_HOST_TAG toolchain" >&2
            HOST_TAG="$FALLBACK_HOST_TAG"
        else
            echo "Could not find prebuilt toolchain dir: $PREBUILT_DIR" >&2
            exit 1
        fi
    else
        echo "Could not find prebuilt toolchain dir: $PREBUILT_DIR" >&2
        exit 1
    fi
fi

TARGET_TRIPLE="aarch64-linux-android"
LINKER="$PREBUILT_DIR/${TARGET_TRIPLE}${API_LEVEL}-clang"
AR="$PREBUILT_DIR/llvm-ar"
TARGET_ENV="$(echo "$TARGET_TRIPLE" | tr '[:lower:]-' '[:upper:]_')"

echo "Building slh_bench_ffi for $TARGET_TRIPLE (ABI $ABI, API $API_LEVEL)"
env -u RUSTC_WRAPPER \
    "CARGO_TARGET_${TARGET_ENV}_LINKER=$LINKER" \
    "CARGO_TARGET_${TARGET_ENV}_AR=$AR" \
    CARGO_TARGET_DIR="$ROOT_DIR/target" \
    cargo build --release -p slh_bench_ffi --target "$TARGET_TRIPLE"

SRC="$ROOT_DIR/target/$TARGET_TRIPLE/release/libslh_bench_ffi.so"
DEST_DIR="$ROOT_DIR/slh_bench_rn/android/app/src/main/jniLibs/$ABI"
DEST="$DEST_DIR/libslh_bench_ffi.so"

if [[ ! -f "$SRC" ]]; then
    echo "Expected shared library not found at $SRC" >&2
    exit 1
fi

mkdir -p "$DEST_DIR"
cp "$SRC" "$DEST"

echo "Copied $SRC to $DEST"
