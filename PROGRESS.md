# Twisky Implementation Progress

## Goal
Implement WhiskyWineInstaller verification methods and integrate wine status indicators into SetupUI.

## Completed

### Core Infrastructure
- [x] **WhiskyWineInstaller** - Base Wine installer class with:
  - `wineURL` static property (searches 6 standard paths)
  - `isWhiskyWineInstalled()` check
  - `verifyWineInstalled()` - Runs `wine --version` synchronously
  - `verifyWineVersion(from:)` - Runs `wine --version` asynchronously
  - `initializePrefix(prefix:)` - Runs `wineboot -i` with proper env vars
  - `installWineViaHomebrew(progress:)` - Full brew output parsing with progress reporting
  - `verifyBottleStructure(path:)` - Validates drive_c structure
  - `isBottleReady(_:)` - Async check for bottle readiness

### SetupView Framework
- [x] **3-step setup flow**: Welcome → Rosetta Check → Wine Install
- [x] GPU detection via `GPUDetector.detect()` + GPTK status (`GPTKDetector`)
- [x] Installation progress states with phase icons and progress bars
- [x] Completion view showing system readiness summary
- [x] TwiskiLogger singleton with file-based logging to `~/Library/Application Support/Twisky/twisky.log`

### Recent Fixes
- [x] Fixed MainActor isolation issues in SetupView.swift (Task.detached → Task)
- [x] Fixed handleDrop concurrent mutation warning in ProgramsView.swift
- [x] Fixed unused try warnings in Logger+Extensions.swift
- [x] Enhanced successConfirmationView to show Wine version after install

## In Progress

### Verification Methods (`WhiskyWineInstaller`)
- [x] All verification methods implemented and tested

### SetupView Enhancements
- [x] Wine version displayed after successful installation

## Blocked

*No blockers currently.*

## Next Steps

- ~~Run the app and verify log output in `~/Library/Application Support/Twisky/twisky.log`~~ ✅
- ~~Test bottle creation and Wine initialization~~ ✅
- ~~Surface execution errors to user in ProgramRow and ProgramCard~~ ✅

## Refactoring Plan

A comprehensive ground-up refactoring plan has been created in `REFACTORING_PLAN.md`.

### Plan Summary
- **8 phases**: DI foundation → Wine module split → Steam/PE → UI decomposition → Data migration → Process supervision → CLI/Testing → Build/CI
- **13 new protocols** to replace 6+ singletons
- **Target**: 12+ test files, 100+ tests, largest file <300 lines, largest view <150 lines
- **Zero user-visible changes** — purely architectural

### Phases (not yet started)
- [ ] Phase 1: DI Foundation & Architecture (Protocols, AppAssembly, singleton removal)
- [ ] Phase 2: Wine Module Split (break Wine.swift 821→7 files)
- [ ] Phase 3: Steam & PE Modules (APITypeDetector, PE consolidation)
- [ ] Phase 4: UI Decomposition (SetupView 679→step views, view models)
- [ ] Phase 5: Data Layer (versioned migration, atomic writes, error overhaul)
- [ ] Phase 6: Process Supervision (ProcessHandle protocol, WineProcess)
- [ ] Phase 7: CLI Enhancement & Testing (5+ new subcommands, 55+ new tests)
- [ ] Phase 8: Build System & CI (GitHub Actions, make targets)

## Notes

- Project uses Swift 6 language mode, macOS 14.0+, Apple Silicon arm64
- All bottle state stored in `~/Library/Application Support/Twisky/bottles.json`
- Wine installation requires Homebrew pre-installed
- Tests require Xcode (XCTest not available in CLT alone)
