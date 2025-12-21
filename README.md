# Running `slh_bench` on iOS and Android

This repo contains:

- the Rust benchmark binary (`slh_bench`)
- a Swift/UIKit runner (`ios_runner`) that spawns the Rust binary inside the iOS simulator bundle
- a minimal Android Studio project (`android_runner`) that copies the bundled Rust binary to writable storage, executes it via `ProcessBuilder`, and shows stdout/stderr inside the app

Follow the platform-specific steps below whenever you need to rebuild and re-run the benches.

---

## iOS simulator workflow

### Prerequisites

1. Xcode + the iOS Simulator (`xcode-select --switch` should point at the correct Xcode).
2. Rust toolchain with the simulator target installed:
   ```bash
   rustup target add aarch64-apple-ios-sim
   ```
3. A booted simulator (e.g. `xcrun simctl boot "iPhone 16e"`).

All commands assume you run them from the repo root.

### 1. Build the Rust benchmark

```bash
cargo build --release --target aarch64-apple-ios-sim
cp target/aarch64-apple-ios-sim/release/slh_bench ios_bundle/slh_bench.app/slh_bench
```

This copies the freshly built binary into the `.app` bundle so the Swift wrapper can spawn it.

### 2. Rebuild the Swift runner (`slh_runner`)

```bash
SDK_PATH=$(xcrun --show-sdk-path --sdk iphonesimulator)
xcrun --sdk iphonesimulator swiftc ios_runner/main.swift \
    -target arm64-apple-ios17.5-simulator \
    -O \
    -parse-as-library \
    -sdk "$SDK_PATH" \
    -o ios_bundle/slh_bench.app/slh_runner
```

The runner copies the bundled `slh_bench` to a writable temp directory, starts it via `posix_spawn`, and streams stdout/stderr into the on-screen text view.

### 3. Re-sign the bundle

The simulator accepts ad-hoc signatures, so a simple `codesign` pass is enough:

```bash
codesign --force --sign - ios_bundle/slh_bench.app/slh_runner
codesign --force --sign - ios_bundle/slh_bench.app/slh_bench
codesign --force --sign - ios_bundle/slh_bench.app
```

You must re-run these after every rebuild of either executable.

### 4. Install + run on the simulator

```bash
xcrun simctl install booted ios_bundle/slh_bench.app
xcrun simctl launch booted com.example.slh-bench
```

In the simulator UI, tap the `slh_bench` icon. The benches run automatically on launch, and you can tap "Run Benches" inside the app to re-run them. The text view shows the benchmark output plus the child process exit status.

#### Optional: capture logs

To tail logs for the app process:

```bash
xcrun simctl spawn booted log stream --style compact --predicate 'process == "slh_runner"'
```

### 5. Iterate

Any time you change the Rust code or the Swift runner:

1. Rebuild the Rust binary (Step 1) and copy it into the `.app`.
2. Rebuild the Swift runner (Step 2).
3. Re-sign the binaries/app (Step 3).
4. Reinstall + launch in the simulator (Step 4).

---

## Android device/emulator workflow

### Prerequisites

1. Android Studio + command-line tools (SDK/NDK 26+). Set `ANDROID_NDK_HOME` to the installed NDK directory (e.g. `$HOME/Library/Android/sdk/ndk/26.3.11579264`).
2. Rust targets for the ABIs you care about (arm64 emulator/device or x86_64 emulator):
   ```bash
   rustup target add aarch64-linux-android x86_64-linux-android
   ```
3. A running emulator or a USB-attached device with `adb` access.

### Quick run (emulator/device)

If you want a one-shot flow (build Rust + build/install APK + launch), run:

```bash
ANDROID_NDK_HOME=/path/to/ndk \
scripts/run_android_emulator.sh
```

The script picks the first `adb` device (or honors `ANDROID_SERIAL`) and runs only on `arm64-v8a` devices/emulators.

```bash
ANDROID_NDK_HOME=/path/to/ndk \
scripts/run_android_emulator.sh arm64-v8a
```

### 1. Build the Rust benchmark for Android

Use the helper script to cross-compile and drop the binary into `android_runner/app/src/main/assets` so the Kotlin app can bundle it. The script accepts either `arm64-v8a` (default) or `x86_64`, matches the Android API level to 28 (configurable via `API_LEVEL`), and copies the output to `slh_bench_<abi>`.

```bash
# Arm64 build (emulator or physical device)
ANDROID_NDK_HOME=/path/to/ndk \
scripts/build_android_binary.sh arm64-v8a

# Optional: x86_64 build for an x86_64 emulator
ANDROID_NDK_HOME=/path/to/ndk \
scripts/build_android_binary.sh x86_64
```

The Android app checks the device's `Build.SUPPORTED_ABIS`, looks for a matching asset (`slh_bench_arm64-v8a`, `slh_bench_x86_64`, or `slh_bench` as a fallback), copies it into the app cache, marks it executable, and spawns it via `ProcessBuilder`.

### 2. Build and install the Android runner (`android_runner`)

Inside `android_runner`, either run `gradle wrapper` once (if you do not already have the Gradle wrapper files) or open the project in Android Studio so it can generate them. Then build/install the debug APK:

```bash
cd android_runner
gradle wrapper                 # one-time, generates ./gradlew (skip if already present)
./gradlew assembleDebug        # or run from Android Studio
./gradlew installDebug         # installs on the connected/booted device
```

The APK is also available at `android_runner/app/build/outputs/apk/debug/app-debug.apk` if you prefer to `adb install` it manually.

### 3. Launch and re-run benches

```bash
adb shell am start -n com.example.slh_bench/.MainActivity
```

The UI is identical to the iOS runner: the Rust benches run automatically on launch, and tapping "Run Benches" re-runs them. Standard output (plus the process exit status) streams into the on-screen log. Use `adb logcat` if you also want system-level diagnostics.

### 4. Iterate

Whenever you change the Rust code or the Android UI:

1. Rebuild + copy the Rust binary (`scripts/build_android_binary.sh ...`).
2. Rebuild/install the Android app (`./gradlew assembleDebug` followed by `./gradlew installDebug`).

That loop keeps the installed APK in sync with your latest benches.
