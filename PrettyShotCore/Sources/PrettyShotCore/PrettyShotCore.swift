// PrettyShotCore - Shared Business Logic for PrettyShot
// A screenshot beautification app for Mac and iPhone

// Re-export all public types for convenience

// MARK: - Models
@_exported import Foundation

// Models are available via direct import:
// - ScreenshotDocument
// - RecognizedTextBlock
// - Annotation
// - AnnotationType
// - AnnotationColor
// - AnnotationProperties
// - StylingOptions
// - CanvasBackground
// - GradientStyle
// - WallpaperType (legacy compatibility type)
// - CanvasShadow
// - DeviceFrame
// - DeviceFrameType
// - DeviceColor
// - EdgePadding
// - AspectRatio
// - ExportOptions
// - ExportFormat
// - ExportResult

// MARK: - Services
// - ImageProcessor
// - OCRService
// - ExportService
// - DeviceFrameService
// - HistoryManager

/// PrettyShotCore version information
public enum PrettyShotCore {
    public static let version = "1.0.0"
    public static let buildNumber = 1

    /// Supported platforms
    public static var platform: String {
        #if os(iOS)
        return "iOS"
        #elseif os(macOS)
        return "macOS"
        #else
        return "Unknown"
        #endif
    }
}
