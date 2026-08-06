<p align="center">
  <img src=".github/icon.png" width="128" height="128" alt="VibeShot Icon">
</p>

<h1 align="center">VibeShot</h1>

<p align="center">
  Turn screenshots into beautiful, share-ready graphics in seconds.<br>
  Stylish backgrounds, device frames, and smart annotation tools — for macOS and iOS.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platforms-macOS%2014%2B%20%7C%20iOS%2017%2B-blue" alt="Platforms">
  <img src="https://img.shields.io/badge/swift-5.9%2B-orange" alt="Swift">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="License"></a>
</p>

---

<p align="center">
  <img src=".github/screenshot-mac.png" width="65%" alt="VibeShot on macOS">
  &nbsp;&nbsp;
  <img src=".github/screenshot-ios.png" width="18%" alt="VibeShot on iOS">
</p>

---

## Features

### Annotation Tools

- **Text-aware annotations** — Underline, highlight, strikethrough, and redact automatically snap to OCR-recognized text
- **Blur & Redact** — Hide sensitive information with gaussian blur or solid redaction
- **Shapes** — Rectangles, circles, arrows, and lines with customizable stroke, fill, and color
- **Freehand drawing** — Sketch directly on your screenshot
- **Text labels** — Add custom text with adjustable font and size

### Backgrounds & Styling

- **50 gradient presets** — From Ocean Blue and Sunset to Cyberpunk and Neon Night
- **Solid colors & transparent** backgrounds
- **Device frames** — iPhone and Mac mockups for professional presentations
- **Shadows** — None, light, medium, heavy, or custom blur/offset/opacity
- **Corner radius** — Adjustable rounded corners
- **Padding** — Uniform or directional with presets
- **Noise texture** — Subtle grain overlay
- **Aspect ratio presets** — 1:1, 4:5, 16:9, 9:16, 3:4, 4:3, or original

### Style Presets

24 one-click presets combining device frames, gradients, and aspect ratios — ready to use for social media, presentations, and docs.

### Export

- **Formats**: PNG, JPEG, HEIC
- **Quality control**: Adjustable compression
- **Scale**: 1x, 2x, or custom
- **Clipboard & file export**

### macOS

- **Global hotkey** (default `Cmd+Shift+2`) — capture and beautify in one step
- **Menu bar** quick access
- **Drag & drop** image import
- **Auto-updates** via Sparkle
- **Undo/Redo** with up to 50 history states

### iOS

- **Share Extension** — beautify screenshots directly from the share sheet
- **Photo library** integration
- **Touch-optimized** annotation controls

### OCR

Built-in text recognition via Apple Vision Framework with multi-language support. Annotations like underline, highlight, and redact automatically detect and snap to recognized text regions.

---

## Getting Started

### Requirements

- Xcode 15.0+
- Swift 5.9+
- [xcodegen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

### Build & Run

```bash
# Generate Xcode project
make gen

# Build and run macOS app
make dev-mac

# Build and run on connected iPhone
make dev

# Run tests
make test

# Check environment
make doctor
```

### Configuration

VibeShot uses [Featurama](https://github.com/featurama-app/featurama-swift) for in-app feature requests.
The SDK is configured with a **publishable client key** (safe to ship in the binary and this repo;
it can only read/post feature requests for this project, like a Crashlytics or Analytics client key).
To run your own fork, replace the key in `VibeShotApp/Sources/VibeShotApp.swift` and
`VibeShotMac/Sources/VibeShotMacApp.swift` with your own Featurama project key.

### Localization

User-facing strings are extracted into String Catalogs (`Localizable.xcstrings` in each app's
`Resources`). To add a language, open the catalog in Xcode, add the language, and translate —
new `Text`/`String` literals in SwiftUI are collected automatically on build
(`SWIFT_EMIT_LOC_STRINGS=YES`).

### Release (macOS)

```bash
# Build signed DMG with Developer ID
make release-mac

# Create GitHub Release + update appcast
make publish-mac
```

---

## Architecture

MVVM with a shared service layer across platforms.

```
VibeShot/
├── VibeShotCore/     # Business logic, models, services
├── VibeShotUI/       # Shared SwiftUI components
├── VibeShotApp/      # iOS app + Share Extension
└── VibeShotMac/      # macOS app
```

### Services

| Service | Purpose |
|---------|---------|
| `ImageProcessor` | Annotation compositing, background rendering |
| `OCRService` | Vision framework text recognition |
| `ExportService` | PNG/JPEG/HEIC export, clipboard |
| `DeviceFrameService` | Device mockup rendering |
| `HistoryManager` | Undo/redo with state snapshots |

### Key Patterns

- **Actors** for thread-safe concurrent processing
- **@Observable / @MainActor** for reactive UI
- **Strict concurrency** enabled on all targets
- **PlatformImage** type alias abstracts UIImage / NSImage
- **`#if os()`** for platform-specific code paths

---

## Keyboard Shortcuts (macOS)

| Shortcut | Action |
|----------|--------|
| `Cmd+Shift+2` | Global: Capture screenshot |
| `Cmd+O` | Open image |
| `Cmd+V` | Paste from clipboard |
| `Cmd+S` | Save / Export |
| `Cmd+Z` | Undo |
| `Cmd+Y` | Redo |

The global hotkey is customizable in Settings.

---

## License

[MIT](LICENSE) &copy; 2024-2026 Max Mannstein
