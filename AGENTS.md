# Twisky - Agent Context

## Build
- `swift build` - Debug build all targets
- `swift build -c release --product Twisky` - Release app binary
- `make app` - Build + assemble .app bundle
- `make sign` - Build + assemble + ad-hoc codesign
- `make run` - Build + sign + launch
- `make release` - Build + package DMG + ZIP
- `swift test` - Run XCTest tests (requires Xcode, not CLT alone)

## Architecture
- 3 SPM targets: `Twisky` (UI), `TwiskyKit` (shared logic), `TwiskyCmd` (CLI)
- Swift 6 language mode, macOS 14.0+, Apple Silicon arm64
- No Xcode - SPM + Makefile + shell scripts
- `BottleVM.shared` singleton (ObservableObject) manages all bottle state
- Bottles persist as JSON in `~/Library/Application Support/Twisky/bottles.json`

## Key Files
- `Sources/TwiskyKit/Wine/` - Bottle, BottleSettings, Wine, BottleData classes
- `Sources/TwiskyKit/Steam/` - SteamGame, VDFParser, SteamLibraryScanner
- `Sources/TwiskyKit/Graphics/` - GPTKDetector, D3DMetalConfig, DXMTConfig
- `Sources/TwiskyKit/Utils/` - Rosetta2, GPUDetector
- `Sources/TwiskyKit/PE/` - PEFile + COFFFileHeader/OptionalHeader/Section + RSRC/*
- `Sources/Twisky/ViewModels/BottleVM.swift` - Singleton CRUD for bottles
- `Sources/Twisky/Views/SteamTab.swift` - Steam library UI using real scanner

## Wine Integration
- `WhiskyWineInstaller` detects Wine at `/opt/homebrew/bin/wine`, `/usr/local/bin/wine`, or GPTK path
- `WhiskyWineInstaller.initializePrefix()` creates Wine prefix + runs `wineboot -i`
- `Wine` class provides per-bottle environment builder + `runProgram()`
- `winePrefixPath` derived from `Bottle.id.uuidString` under Application Support

## Steam
- `SteamLibraryScanner.shared.scanGames(bottle:)` scans `libraryfolders.vdf` + `appmanifest_*.acf`
- VDFParser handles Valve KeyValues format with comment support
- API type detection via DLL presence in game directories
- `SteamHelper.isSteamInstalled(bottle:)` checks for `steam.exe`
- `SteamSetupSheet` creates a Steam Gaming bottle via BottleVM

## Graphics Detection
- `GPTKDetector.detect()` checks 3 paths for GPTK, extracts version, D3DMetal, MetalFX
- `GPUDetector.detect()` gets chip name, Metal family, unified memory via sysctl
- SetupView shows real GPU/GPTK status in welcome and complete screens

## Bottle Creation
- `BottleVM.createBottle()` creates Bottle object, saves JSON, fires async wineboot
- BottleCreationView offers Standard/Gaming/Steam templates with preset settings
- Wine prefix directory is created asynchronously at creation time

## Testing
- Tests in `Tests/TwiskyKitTests/` using XCTest
- VDFParser tests use mock VDF string inputs (pure logic, no file I/O)
- PEFile tests generate minimal valid PE binaries in memory + temp files
- `swift test` requires Xcode (XCTest not available in CLT alone)
