import Foundation
import CoreGraphics

#if canImport(UniformTypeIdentifiers)
import UniformTypeIdentifiers
#endif

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Utility functions for image processing
public enum ImageUtilities {

    // MARK: - Image Loading

    /// Loads an image from data
    public static func loadImage(from data: Data) -> PlatformImage? {
        #if canImport(UIKit)
        return UIImage(data: data)
        #elseif canImport(AppKit)
        return NSImage(data: data)
        #endif
    }

    /// Loads an image from a URL
    public static func loadImage(from url: URL) async throws -> PlatformImage {
        let data = try Data(contentsOf: url)
        guard let image = loadImage(from: data) else {
            throw ImageError.loadFailed
        }
        return image
    }

    // MARK: - Image Properties

    /// Returns the size of an image in pixels
    public static func pixelSize(of image: PlatformImage) -> CGSize {
        #if canImport(UIKit)
        let scale = image.scale
        return CGSize(
            width: image.size.width * scale,
            height: image.size.height * scale
        )
        #elseif canImport(AppKit)
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return image.size
        }
        return CGSize(width: cgImage.width, height: cgImage.height)
        #endif
    }

    /// Returns the aspect ratio of an image
    public static func aspectRatio(of image: PlatformImage) -> CGFloat {
        let size = image.size
        guard size.height > 0 else { return 1 }
        return size.width / size.height
    }

    /// Determines if an image is in portrait orientation
    public static func isPortrait(_ image: PlatformImage) -> Bool {
        aspectRatio(of: image) < 1
    }

    /// Determines if an image is in landscape orientation
    public static func isLandscape(_ image: PlatformImage) -> Bool {
        aspectRatio(of: image) > 1
    }

    // MARK: - Image Resizing

    /// Resizes an image to fit within a maximum dimension
    public static func resize(
        _ image: PlatformImage,
        maxDimension: CGFloat
    ) -> PlatformImage? {
        let size = image.size
        let maxCurrent = max(size.width, size.height)

        guard maxCurrent > maxDimension else {
            return image
        }

        let scale = maxDimension / maxCurrent
        let newSize = CGSize(
            width: size.width * scale,
            height: size.height * scale
        )

        return resize(image, to: newSize)
    }

    /// Resizes an image to a specific size
    public static func resize(
        _ image: PlatformImage,
        to newSize: CGSize
    ) -> PlatformImage? {
        #if canImport(UIKit)
        UIGraphicsBeginImageContextWithOptions(newSize, false, image.scale)
        defer { UIGraphicsEndImageContext() }

        image.draw(in: CGRect(origin: .zero, size: newSize))
        return UIGraphicsGetImageFromCurrentImageContext()
        #elseif canImport(AppKit)
        let newImage = NSImage(size: newSize)
        newImage.lockFocus()
        image.draw(
            in: CGRect(origin: .zero, size: newSize),
            from: CGRect(origin: .zero, size: image.size),
            operation: .copy,
            fraction: 1.0
        )
        newImage.unlockFocus()
        return newImage
        #endif
    }

    // MARK: - Clipboard

    /// Gets an image from the clipboard
    @MainActor
    public static func imageFromClipboard() -> PlatformImage? {
        #if canImport(UIKit)
        return UIPasteboard.general.image
        #elseif canImport(AppKit)
        return imageFromPasteboard(NSPasteboard.general)
        #endif
    }

    /// Checks if the clipboard contains an image
    @MainActor
    public static func clipboardHasImage() -> Bool {
        #if canImport(UIKit)
        return UIPasteboard.general.hasImages
        #elseif canImport(AppKit)
        return clipboardHasImage(in: NSPasteboard.general)
        #endif
    }

    #if canImport(AppKit)
    /// Reads the first image-like payload from a specific pasteboard.
    /// Internal for testing.
    @MainActor
    static func imageFromPasteboard(_ pasteboard: NSPasteboard) -> NSImage? {
        if let image = NSImage(pasteboard: pasteboard) {
            return image
        }

        let preferredTypes: [NSPasteboard.PasteboardType] = [
            .tiff,
            .png,
            NSPasteboard.PasteboardType(rawValue: "public.jpeg"),
            NSPasteboard.PasteboardType(rawValue: "public.heic")
        ]

        if let type = pasteboard.availableType(from: preferredTypes),
           let data = pasteboard.data(forType: type),
           let image = NSImage(data: data) {
            return image
        }

        let urlOptions: [NSPasteboard.ReadingOptionKey: Any] = [
            .urlReadingFileURLsOnly: true
        ]
        if let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self], options: urlOptions) as? [URL] {
            for fileURL in fileURLs where isImageFileURL(fileURL) {
                if let image = NSImage(contentsOf: fileURL) {
                    return image
                }
            }
        }

        return nil
    }

    /// Checks whether a specific pasteboard contains at least one image payload.
    /// Internal for testing.
    @MainActor
    static func clipboardHasImage(in pasteboard: NSPasteboard) -> Bool {
        if NSImage(pasteboard: pasteboard) != nil {
            return true
        }

        if pasteboard.canReadItem(withDataConformingToTypes: [
            NSPasteboard.PasteboardType.tiff.rawValue,
            NSPasteboard.PasteboardType.png.rawValue,
            "public.jpeg",
            "public.heic"
        ]) {
            return true
        }

        let urlOptions: [NSPasteboard.ReadingOptionKey: Any] = [
            .urlReadingFileURLsOnly: true
        ]
        if let fileURLs = pasteboard.readObjects(forClasses: [NSURL.self], options: urlOptions) as? [URL] {
            return fileURLs.contains(where: { isImageFileURL($0) })
        }

        return false
    }

    private static func isImageFileURL(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }

        #if canImport(UniformTypeIdentifiers)
        if let type = UTType(filenameExtension: url.pathExtension.lowercased()) {
            return type.conforms(to: .image)
        }
        #endif

        let fallbackExtensions = Set(["png", "jpg", "jpeg", "heic", "heif", "tif", "tiff", "bmp", "gif", "webp"])
        return fallbackExtensions.contains(url.pathExtension.lowercased())
    }
    #endif

    // MARK: - Errors

    public enum ImageError: Error, LocalizedError {
        case loadFailed
        case resizeFailed
        case conversionFailed

        public var errorDescription: String? {
            switch self {
            case .loadFailed:
                return "Failed to load image"
            case .resizeFailed:
                return "Failed to resize image"
            case .conversionFailed:
                return "Failed to convert image format"
            }
        }
    }
}

// MARK: - CGRect Extensions

extension CGRect {
    /// Returns the center point of the rect
    public var center: CGPoint {
        CGPoint(x: midX, y: midY)
    }

    /// Creates a rect from two points (e.g., for drawing)
    public init(from point1: CGPoint, to point2: CGPoint) {
        let minX = min(point1.x, point2.x)
        let minY = min(point1.y, point2.y)
        let width = abs(point2.x - point1.x)
        let height = abs(point2.y - point1.y)
        self.init(x: minX, y: minY, width: width, height: height)
    }

    /// Expands the rect by the given amount on all sides
    public func expanded(by amount: CGFloat) -> CGRect {
        insetBy(dx: -amount, dy: -amount)
    }

    /// Scales the rect by the given factor
    public func scaled(by factor: CGFloat) -> CGRect {
        CGRect(
            x: origin.x * factor,
            y: origin.y * factor,
            width: width * factor,
            height: height * factor
        )
    }
}

// MARK: - CGPoint Extensions

extension CGPoint {
    /// Calculates the distance to another point
    public func distance(to other: CGPoint) -> CGFloat {
        sqrt(pow(x - other.x, 2) + pow(y - other.y, 2))
    }

    /// Returns a point offset by the given amounts
    public func offset(dx: CGFloat, dy: CGFloat) -> CGPoint {
        CGPoint(x: x + dx, y: y + dy)
    }
}
