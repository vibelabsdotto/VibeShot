# CLAUDE.md

## Context Maintenance

- Der operative Projektkontext wird in der zentralisierten `AGENTS.md`-Datei des jeweiligen Repositories gepflegt.
- Wenn sich Architektur, Commands, Tech-Stack oder Agent-Regeln ändern, pflege diese Anpassungen primär in `AGENTS.md`.
- `CLAUDE.md`/`Cloud.md` kann ergänzende Details enthalten, aber `AGENTS.md` ist die führende Quelle für Agenten-Kontext.

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

PrettyShot is a screenshot-beautification app for macOS and iOS. It transforms screenshots into professional graphics with stylish backgrounds, device frames, and annotation tools.

**Tech Stack**: Swift 5.9+, SwiftUI, Vision Framework, Core Graphics, Core Image
**Platforms**: iOS 17+, macOS 14+
**Architecture**: MVVM with service layer

## Build Commands

```bash
# Build macOS app
swift build --target PrettyShotMac

# Run macOS app
swift run PrettyShotMac

# Run all tests
swift test

# Open in Xcode (open Package.swift directly)
```

## Architecture

### Package Structure

The project uses Swift Package Manager with two shared libraries:

- **PrettyShotCore** - Business logic (models, services, view models)
- **PrettyShotUI** - Shared UI components
- **PrettyShotApp** - iOS app target
- **PrettyShotMac** - macOS app target

### Service Layer (PrettyShotCore/Services)

| Service | Purpose |
|---------|---------|
| `ImageProcessor` (actor) | Applies annotations, composites background/shadow/padding, Core Graphics rendering |
| `OCRService` (actor) | Vision framework text recognition, multi-language support |
| `ExportService` | PNG/JPEG/HEIC export, clipboard operations |
| `DeviceFrameService` | Device mockup rendering (iPhone, iPad, Mac) |
| `HistoryManager<State>` | Generic undo/redo with state snapshots (max 50 entries) |

### Key Patterns

- **EditorViewModel** (@Observable, @MainActor) - Central coordinator connecting UI to all services
- **PlatformImage** type alias - Abstracts UIImage (iOS) / NSImage (macOS)
- **Platform conditionals** - `#if os(iOS)` / `#if os(macOS)` for platform-specific code
- **Actor model** - Thread-safe concurrent operations in services
- **Sendable** - Strict concurrency enabled on all targets

### Data Flow

```
EditorScreen → EditorViewModel → Services (ImageProcessor, OCRService, etc.)
                    ↓
              ScreenshotDocument (holds image, annotations, styling, OCR results)
```

### Annotation Types

underline, highlight, redact, blur, strikethrough, text, rectangle, arrow, circle, line

### Background Types

solidColor, gradient, wallpaper, transparent

## macOS-Specific Features

- Global hotkeys via Carbon.HIToolbox (⌘⇧P opens app, ⌘⇧0)
- App menu with keyboard shortcuts (⌘O open, ⌘V paste, ⌘E export, ⌘Z/⌘⇧Z undo/redo)
- AppDelegate pattern with Settings window

## Resources

- `Resources/Backgrounds/` - Wallpaper textures (mesh patterns, abstract)
- `Resources/DeviceFrames/` - Device mockup frames
- `Resources/Assets/` - App icons and asset catalog
