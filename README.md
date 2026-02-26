# PrettyShot

Screenshot-Beautification-App für Mac und iPhone. Verwandle Screenshots in Sekunden in professionelle Grafiken – mit stylischen Hintergründen, Device-Frames und smarten Annotation-Tools.

## Features

### Core Features
- **Screenshot Import**: Drag & Drop, Clipboard (⌘V), Share Sheet (iOS)
- **OCR Text-Erkennung**: Automatische Texterkennung via Apple Vision Framework
- **Annotation Tools**:
  - Underline / Highlight / Strikethrough (automatisch auf erkanntem Text)
  - Redact (Schwärzen sensitiver Daten)
  - Blur (Weichzeichnen)
  - Shapes (Rechtecke, Kreise, Pfeile, Linien)
  - Text-Annotations
- **Styling**:
  - Hintergründe (Farben, Gradienten, Wallpapers)
  - Abgerundete Ecken
  - Schatten (None, Light, Medium, Heavy)
  - Device Frames (iPhone, iPad, Mac)
  - Padding
- **Export**: PNG, JPEG, HEIC mit wählbarer Qualität

### Plattformen
- **iOS 17+**
- **macOS 14+**

## Projektstruktur

```
PrettyShot/
├── Package.swift                    # Root Package manifest
├── PrettyShotCore/                  # Shared Business Logic
│   ├── Sources/PrettyShotCore/
│   │   ├── Models/
│   │   │   ├── Annotation.swift
│   │   │   ├── ExportOptions.swift
│   │   │   ├── ScreenshotDocument.swift
│   │   │   └── StylingOptions.swift
│   │   ├── Services/
│   │   │   ├── DeviceFrameService.swift
│   │   │   ├── ExportService.swift
│   │   │   ├── HistoryManager.swift
│   │   │   ├── ImageProcessor.swift
│   │   │   └── OCRService.swift
│   │   ├── ViewModels/
│   │   │   └── EditorViewModel.swift
│   │   └── Utilities/
│   │       └── ImageUtilities.swift
│   └── Tests/
├── PrettyShotUI/                    # Shared UI Components
│   ├── Sources/PrettyShotUI/
│   │   ├── Components/
│   │   │   ├── BackgroundPicker.swift
│   │   │   ├── ColorPicker.swift
│   │   │   ├── ExportSheet.swift
│   │   │   ├── ScreenshotCanvas.swift
│   │   │   ├── StylingPanel.swift
│   │   │   └── ToolPicker.swift
│   │   ├── Screens/
│   │   │   └── EditorScreen.swift
│   │   └── Styles/
│   │       └── Theme.swift
│   └── Tests/
├── PrettyShotApp/                   # iOS App Target
│   ├── Sources/
│   │   └── PrettyShotApp.swift
│   ├── ShareExtension/
│   │   └── ShareViewController.swift
│   └── Resources/
└── PrettyShotMac/                   # macOS App Target
    ├── Sources/
    │   └── PrettyShotMacApp.swift
    └── Resources/
```

## Build & Run

### Voraussetzungen
- Xcode 15.0+
- Swift 5.9+

### macOS App bauen
```bash
cd PrettyShot
swift build --target PrettyShotMac
swift run PrettyShotMac
```

### Tests ausführen
```bash
swift test
```

### Xcode Projekt generieren
```bash
swift package generate-xcodeproj
# oder öffne Package.swift direkt in Xcode
```

## Architektur

### MVVM
- **Models**: Datenstrukturen (Annotation, StylingOptions, ExportOptions)
- **ViewModels**: EditorViewModel koordiniert alle Services
- **Views**: SwiftUI Components in PrettyShotUI

### Services
- **OCRService**: Texterkennung via Vision Framework
- **ImageProcessor**: Bildverarbeitung (Annotations, Compositing)
- **ExportService**: Export in verschiedene Formate
- **DeviceFrameService**: Device-Mockup Rendering
- **HistoryManager**: Undo/Redo Support

### Code-Sharing
Maximale Wiederverwendung durch:
- Shared Swift Packages (PrettyShotCore, PrettyShotUI)
- `#if os()` Direktiven für plattformspezifischen Code
- `PlatformImage` typealias für UIImage/NSImage

## Keyboard Shortcuts (macOS)

| Shortcut | Aktion |
|----------|--------|
| ⌘V | Aus Clipboard einfügen |
| ⌘Z | Undo |
| ⌘⇧Z | Redo |
| ⌘E | Export |
| ⌘O | Bild öffnen |
| ⌘⇧P | Global: PrettyShot öffnen |

## Lizenz

Copyright © 2024. All rights reserved.
