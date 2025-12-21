#!/usr/bin/env bash
set -euo pipefail

ABI="${1:-arm64-v8a}"
API_LEVEL="${API_LEVEL:-28}"

if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
    echo "ANDROID_NDK_HOME is not set. Point it at your installed NDK directory." >&2
    exit 1
fi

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

case "$ABI" in
    arm64-v8a)
        TARGET_TRIPLE="aarch64-linux-android"
        ;;
    x86_64)
        TARGET_TRIPLE="x86_64-linux-android"
        ;;
    *)
        echo "Unsupported ABI '$ABI'. Use arm64-v8a or x86_64." >&2
        exit 1
        ;;
esac

LINKER="$PREBUILT_DIR/${TARGET_TRIPLE}${API_LEVEL}-clang"
AR="$PREBUILT_DIR/llvm-ar"

TARGET_ENV="$(echo "$TARGET_TRIPLE" | tr '[:lower:]-' '[:upper:]_')"

echo "Building slh_bench for $TARGET_TRIPLE (ABI $ABI, API $API_LEVEL)"
env \
    "CARGO_TARGET_${TARGET_ENV}_LINKER=$LINKER" \
    "CARGO_TARGET_${TARGET_ENV}_AR=$AR" \
    cargo build --release --target "$TARGET_TRIPLE"

SRC="target/$TARGET_TRIPLE/release/slh_bench"
DEST_ASSET="android_runner/app/src/main/assets/slh_bench_${ABI}"
DEST_LIB="android_runner/app/src/main/jniLibs/${ABI}/libslh_bench.so"

if [[ ! -f "$SRC" ]]; then
    echo "Expected binary not found at $SRC" >&2
    exit 1
fi

mkdir -p "$(dirname "$DEST_ASSET")" "$(dirname "$DEST_LIB")"
cp "$SRC" "$DEST_ASSET"
cp "$SRC" "$DEST_LIB"
chmod +x "$DEST_ASSET" "$DEST_LIB"

echo "Copied $SRC to $DEST_ASSET and $DEST_LIB"
