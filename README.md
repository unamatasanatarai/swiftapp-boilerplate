# SwiftApp

<p align="center">
  <img src="Resources/AppIcon.png" width="128" height="128" alt="SwiftApp Icon" />
</p>

![Swift](https://img.shields.io/badge/Swift-5.7+-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-macOS%2012.0+-000000?logo=apple&logoColor=white)
![Framework](https://img.shields.io/badge/Framework-AppKit-0D96F6)
![Architecture](https://img.shields.io/badge/Arch-arm64%20%7C%20x86__64-555555)
![Build](https://img.shields.io/badge/Build-Make%20%2B%20swiftc-4EAA25?logo=gnu-bash&logoColor=white)
![License](https://img.shields.io/badge/License-GPL--2.0-blue.svg)

A zero-dependency macOS application boilerplate written in native Swift and AppKit. It provides a configurable foundation for menu bar apps, standard Dock/window desktop apps, or hybrid applications without requiring an `.xcodeproj`. The repository replaces Xcode build overhead with direct `swiftc` compilation, incremental debug builds, TCC-persistent ad-hoc code signing, universal DMG packaging, and automated release workflows.

## Features

- **Three Application UI Modes**: Switch between `both` (Dock icon, window, and status bar item), `statusbar` (menu bar only with `LSUIElement=true`), and `dock` (window and Dock icon only) via `make setup`, backed by templates in `templates/`.
- **Fast Incremental Debug & Optimized Release Builds**: `make debug` and `make run` compile incrementally into `.build/debug/<arch>` using `-Onone` and `output-file-map.json`; `make build` compiles release binaries with `-Osize`, Whole-Module Optimization, ThinLTO, and dead-code stripping.
- **Automatic Icon Pipeline**: Regenerates `Resources/AppIcon.icns` from `Resources/AppIcon.png` via `sips` and `iconutil` whenever the PNG changes, and scales `AppIcon.png` to `18x18` pt in `StatusBarController` for the menu bar item.
- **Universal Binary & Styled DMG Packaging**: Compiles `arm64` and `x86_64` slices in parallel, merges them with `lipo`, generates a Retina `.background/background.tiff` via `tiffutil`, and lays out the Finder icon view (`make dmg`).
- **TCC-Persistent Ad-Hoc Code Signing**: Signs `.app` bundles with hardened runtime (`--options runtime`) and a designated requirement pinned to `BUNDLE_ID` (`designated => identifier "<BUNDLE_ID>"`) so macOS permissions persist across local rebuilds.
- **Lazy Window, About Link & Double-Cmd+Q HUD**: `AppDelegate` allocates the main `NSWindow` lazily on demand, adds a clickable `AppConfig.repositoryURL` link to the standard About panel, and intercepts `Cmd+Q` with a floating, click-through `RoundedHUDView` (`Press ⌘Q again to quit`) within a 2-second window.
- **One-Shot Setup & Optional Cleanup**: `make setup` configures `scripts/config.sh`, `Package.swift`, and `AppDelegate.swift`, then asks `Cleanup? (yes/no)` to optionally remove `templates/`, asset generators, `scripts/setup.sh`, and the `setup` Makefile target.
- **Code Coverage & CRAP Quality Gate**: `make coverage` exports LLVM coverage (`build/coverage/export.json`), and `make crap` enforces a per-function CRAP score `<= 6` against `tools/crap/baseline.json`.
- **Automated Release Workflow**: `make release <x.y.z>` validates semantic versions and git state, summarizes commits via the Gemini API, runs unit tests, builds the DMG, commits `VERSION` and `BUILD_NUMBER`, tags `v<x.y.z>`, pushes, and publishes a GitHub Release via `gh`.

## Tech Stack

- **Language**: Swift 5.7+
- **Frameworks**: AppKit, Cocoa, Foundation, `os.Logger`
- **Build & Packaging**: GNU Make, Bash, `swiftc`, `lipo`, `codesign`, `sips`, `iconutil`, `PlistBuddy`
- **Testing**: Native Swift test runner (`Tests/AppTests/TestMain.swift`)
- **Release Tooling**: Git, `curl`, `jq`, GitHub CLI (`gh`), Gemini API

## Project Structure

```text
Makefile                        Build, run, test, DMG, and release orchestration
Package.swift                   Swift Package Manager manifest (macOS 12.0+)
VERSION                         Semantic version (X.Y.Z)
BUILD_NUMBER                    Auto-incrementing build counter
LICENSE                         GNU General Public License v2.0
.release.sh                     Hook configuration for grel releases
Sources/
  App/
    Main.swift                  @main entry point and NSApplication bootstrap
    AppConfig.swift             Bundle metadata, version, and build number resolution
    AppDelegate.swift           Application lifecycle, main menu, window, and Cmd+Q HUD
    StatusBarController.swift   NSStatusItem setup, menu actions, and icon rendering
templates/
  AppDelegate.both.swift        Template for Dock + status bar mode
  AppDelegate.dock.swift        Template for Dock-only mode
  AppDelegate.statusbar.swift   Template for status bar-only mode
Tests/
  AppTests/
    TestMain.swift              Native test runner entry point
    AppTests.swift              Unit tests for AppConfig, StatusBarController, and AppDelegate
Resources/
  AppIcon.png                   Source application and status bar icon
  AppIcon.icns                  Generated macOS icon bundle
  dmg_background.png            DMG installer background (1x, 768x512)
  dmg_background@2x.png         DMG installer background (2x, 1536x1024)
scripts/
  config.sh                     App metadata, target architectures, and signing config
  setup.sh                      Interactive bundle ID, name, UI mode, and cleanup setup
  build_helpers.sh              SDK path caching, incremental swiftc, and .icns generation
  build.sh                      App bundle compilation, Info.plist generation, and signing
  test.sh                       Incremental unit test compilation and execution
  coverage.sh                   Instrumented test run and LLVM coverage export
  build_dmg.sh                  Universal release build and styled DMG packaging
  release.sh                    Release validation, Gemini release notes, and publishing
  generate_icons.swift          Utility script to regenerate a placeholder AppIcon.png
  generate_dmg_background.swift Utility script to regenerate placeholder DMG backgrounds
tools/
  crap/                         CRAP complexity/coverage gate runner and baseline
```

## Installation

### Prerequisites

- macOS 12.0 or later
- Xcode Command Line Tools (`swiftc`, `xcrun`, `codesign`, `lipo`, `sips`, `iconutil`)
- `make` and `bash`
- For `make release` only: `git`, `curl`, `jq`, `gh` (authenticated), and a `GEMINI_API_KEY` environment variable

### Setup

```bash
git clone <repository-url>
cd swift-boilerplate
make setup
```

`make setup` prompts for the bundle identifier, executable name, display name, UI mode (`both`, `statusbar`, or `dock`), and whether to clean up boilerplate files (`Cleanup?`). It updates `scripts/config.sh`, `Package.swift`, and copies the matching template into `Sources/App/AppDelegate.swift`. You can also pass arguments non-interactively:

```bash
./scripts/setup.sh com.example.MyApp MyApp "My App" both
```

## Usage

| Command | Description |
|---|---|
| `make help` | List available Makefile targets |
| `make setup` | Configure bundle ID, app name, display name, and UI mode |
| `make debug` | Fast incremental single-architecture debug build (`-Onone`) |
| `make build` | Release build (`-Osize`, WMO, ThinLTO) into `build/<APP_DISPLAY_NAME>.app` |
| `make run` | Terminate running instances, run a debug build, and launch the app |
| `make kill` | Terminate running instances of the app |
| `make test` | Compile and run the native Swift unit test suite |
| `make coverage` | Run tests with coverage instrumentation (`build/coverage/export.json`) |
| `make crap` | Recompute coverage and fail if any function exceeds the CRAP threshold (`<= 6`) |
| `make crap-baseline` | Regenerate `tools/crap/baseline.{json,html}` |
| `make dmg` | Build universal (`arm64` + `x86_64`) `.app` and styled DMG package |
| `make release <x.y.z>` | Run tests, build DMG, generate release notes, tag, push, and publish |
| `make revoke` | Reset TCC permissions (`tccutil`) and flush LaunchServices and QuickLook caches |
| `make clean` | Remove `build/`, `.build/`, and `/tmp/RunSwiftTests*` |

## Configuration

Application and build settings live in `scripts/config.sh` and support environment overrides:

| Variable | Default | Purpose |
|---|---|---|
| `APP_NAME` | `SwiftApp` | Executable and internal target name |
| `APP_DISPLAY_NAME` | `Swift App` | Bundle display name shown in Finder and Dock |
| `BUNDLE_ID` | `com.unamatasanatarai.SwiftApp` | Bundle identifier and ad-hoc signing requirement |
| `APP_MODE` | `both` | UI mode (`both`, `statusbar`, `dock`) |
| `MIN_MACOS_VERSION` | `12.0` | Minimum deployment target passed to `swiftc` |
| `ARCHS` | `host` | Target architectures for `build`/`debug` (`host`, `arm64`, `x86_64`) |
| `RELEASE_ARCHS` | `arm64 x86_64` | Target architectures for `make dmg` |
| `SIGNING_IDENTITY` | `-` | Code signing identity (`-` for ad-hoc or Developer ID) |
| `LS_UI_ELEMENT` | `false` | Sets `LSUIElement` in `Info.plist` (`true` hides Dock icon) |
| `COPYRIGHT` | `Copyright © <year>. All rights reserved.` | `NSHumanReadableCopyright` in `Info.plist` |

Additional build and release controls:

- `VERSION` and `BUILD_NUMBER` files are the single source of truth for `CFBundleShortVersionString` and `CFBundleVersion`. Every build increments `BUILD_NUMBER`.
- `DEBUG=1`, `FAST_BUILD=1`, and `REGISTER_CACHE=1` control debug compilation and LaunchServices/QuickLook cache refreshes in `scripts/build.sh`.
- `GEMINI_API_KEY` (required for `make release`) and `GEMINI_MODEL` (default: `gemini-3.8-flash`) configure release note generation in `scripts/release.sh`.

## Tests

The test suite uses a custom native runner in `Tests/AppTests/TestMain.swift` without XCTest dependencies:

```bash
make test
make coverage
make crap
```

- `scripts/test.sh` compiles `Sources/App/*.swift` (excluding `@main`) together with `Tests/AppTests/*.swift` incrementally into `.build/test/RunSwiftTests` and executes all assertions, reporting per-test and total execution times.
- `scripts/coverage.sh` builds with `-profile-generate -profile-coverage-mapping` and exports LLVM coverage JSON to `build/coverage/export.json`.
- `tools/crap/run.sh --recompute` evaluates cyclomatic complexity and coverage per function, failing if any function exceeds a CRAP score of `6` or regresses against `tools/crap/baseline.json`.

## License

This project is licensed under the GNU General Public License v2.0. See [LICENSE](LICENSE) for details.
