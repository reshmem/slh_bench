# slh_bench

This repo benchmarks SLH-DSA signing and verification across iOS, Android, and React Native.

It includes:
- Rust bench binary (`slh_bench`)
- iOS Swift runner (`ios_runner`) that spawns the Rust binary inside a simulator bundle
- Android runner app (`android_runner`) that executes the bundled Rust binary via `ProcessBuilder`
- React Native app (`slh_bench_rn`) that calls a shared Rust core via native modules or runs a TypeScript benchmark

---

## Bench overview

The bench runs three parameter sets:
- SHAKE-128f (fast)
- SHAKE-128s (small)
- SHAKE-256f

For each parameter set it benchmarks sign and verify across message sizes:
- 32 bytes
- 1 KB
- 8 KB
- 64 KB

Output is plain text and includes per-case timings plus signature size.

---

## macOS prerequisites

### System tools
- Xcode + iOS Simulator (`xcode-select --switch` should point at Xcode)
- Android Studio (SDK + NDK + Platform Tools)
- CocoaPods
- Node.js (for React Native)

Install via Homebrew:

```bash
brew install --cask android-studio
brew install --cask xcode
brew install cocoapods
brew install openjdk@17
brew install node
brew install watchman
brew install android-platform-tools
```

Xcode setup (after installing Xcode):

```bash
sudo xcode-select --switch /Applications/Xcode.app
sudo xcodebuild -license accept
xcodebuild -runFirstLaunch
```

Simulator setup (inside Xcode):
- Open Xcode → Settings → Platforms and install an iOS Simulator runtime (e.g., iOS 17.5+).
- Open Xcode → Window → Devices and Simulators to create a device (e.g., iPhone 16e).

### Rust
```bash
rustup target add aarch64-apple-ios-sim
rustup target add aarch64-linux-android x86_64-linux-android
```

RN iOS note: the Rust XCFramework build requires `aarch64-apple-ios-sim`.

### Android paths
Set these to your installed locations:
```bash
export ANDROID_NDK_HOME="$HOME/Library/Android/sdk/ndk/26.3.11579264"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export ANDROID_SDK_ROOT="$HOME/Library/Android/sdk"
```

### Java (Android builds)
Android builds require JDK 17. On macOS:
```bash
brew install openjdk@17
```

The repo pins Gradle to the JDK 17 path via `slh_bench_rn/android/gradle.properties`.

---

## Native iOS runner (Swift)

Use the scripts below; no manual steps are required.

```bash
scripts/build_ios_native.sh
scripts/run_ios_native.sh
```

---

## Native Android runner (Kotlin)

Use the scripts below; no manual steps are required.

```bash
ANDROID_NDK_HOME=/path/to/ndk \
scripts/build_android_native.sh
scripts/run_android_native.sh
```

---

## React Native runner (iOS + Android)

The RN app uses a shared Rust core (`slh_bench_core`) and an FFI layer (`slh_bench_ffi`).

Use the scripts below; no manual steps are required.

```bash
# Build Rust artifacts
scripts/build_rn_ios.sh
ANDROID_NDK_HOME=/path/to/ndk \
scripts/build_rn_android.sh

# Run
scripts/run_rn_ios.sh
scripts/run_rn_android.sh
```

---

## Helper scripts

From the repo root:
- `scripts/build_ios_native.sh` build + sign native iOS simulator app
- `scripts/run_ios_native.sh` install + launch native iOS app (boots iPhone 16e if needed)
- `scripts/build_android_binary.sh` build Rust binary for Android runner
- `scripts/build_android_native.sh` build + install Android runner (arm64)
- `scripts/run_android_emulator.sh` build + install + launch Android runner (arm64 only)
- `scripts/run_android_native.sh` launch Android runner
- `scripts/build_rn_ios.sh` build Rust XCFramework for RN iOS
- `scripts/build_rn_android.sh` build Rust shared lib for RN Android (arm64)
- `scripts/run_rn_ios.sh` pod install + run RN iOS app
- `scripts/run_rn_android.sh` run RN Android app with SDK env vars

---

## Native vs React Native

Native apps (`ios_runner`, `android_runner`) execute the standalone Rust binary and display its stdout.
React Native (`slh_bench_rn`) can benchmark either the Rust core (FFI) or the TypeScript
implementation from `@noble/post-quantum`, returning the output as a string.

Both produce the same bench output format.
