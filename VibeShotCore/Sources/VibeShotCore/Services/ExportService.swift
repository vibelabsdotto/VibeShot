import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Service for exporting processed images in various formats
public actor ExportService {

    // MARK: - Types

    public enum ExportError: Error, LocalizedError, Sendable {
        case invalidImage
        case encodingFailed
        case destinationCreationFailed
        case fileWriteFailed(Error)
        case unsupportedFormat

        public var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "The image to export is invalid"
            case .encodingFailed:
                return "Failed to encode the image"
            case .destinationCreationFailed:
                return "Failed to create export destination"
            case .fileWriteFailed(let error):
                return "Failed to write file: \(error.localizedDescription)"
            case .unsupportedFormat:
                return "The export format is not supported"
            }
        }
    }

    // MARK: - Initialization

    public init() {}

    // MARK: - Public Methods

    /// Exports an image to data with the specified options
    /// - Parameters:
    ///   - image: The image to export
    ///   - options: Export options
    /// - Returns: Export result containing the data and metadata
    public func export(
        image: PlatformImage,
        options: ExportOptions = .default
    ) async throws -> ExportResult {
        guard let cgImage = image.cgImageRepresentation else {
            throw ExportError.invalidImage
        }

        let scaledImage = try await scaleImageIfNeeded(cgImage, options: options, originalSize: image.size)
        let data = try encodeImage(scaledImage, format: options.format, quality: options.quality)

        let finalSize = CGSize(
            width: CGFloat(scaledImage.width),
            height: CGFloat(scaledImage.height)
        )

        return ExportResult(data: data, format: options.format, size: finalSize)
    }

    /// Exports an image directly to a file
    /// - Parameters:
    ///   - image: The image to export
    ///   - url: The destination URL
    ///   - options: Export options
    /// - Returns: Export result
    public func export(
        image: PlatformImage,
        to url: URL,
        options: ExportOptions = .default
    ) async throws -> ExportResult {
        let result = try await export(image: image, options: options)

        do {
            try result.data.write(to: url)
        } catch {
            throw ExportError.fileWriteFailed(error)
        }

        return result
    }

    /// Exports a screenshot render snapshot (processes and exports in one step)
    /// - Parameters:
    ///   - input: Immutable snapshot of the document state to export
    ///   - processor: The image processor to use
    ///   - options: Export options
    /// - Returns: Export result
    public func exportDocument(
        _ input: DocumentRenderInput,
        using processor: ImageProcessor,
        options: ExportOptions = .default
    ) async throws -> ExportResult {
        let processedImage = try await processor.processDocument(input)
        return try await export(image: processedImage, options: options)
    }

    /// Copies an image to the system clipboard
    /// - Parameters:
    ///   - image: The image to copy
    ///   - format: The format to use (PNG recommended for clipboard)
    @MainActor
    public func copyToClipboard(image: PlatformImage, format: ExportFormat = .png) async throws {
        let result = try await export(image: image, options: ExportOptions(format: format))

        #if canImport(UIKit)
        UIPasteboard.general.setData(result.data, forPasteboardType: format.utType.identifier)
        #elseif canImport(AppKit)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setData(result.data, forType: format.pasteboardType)
        #endif
    }

    /// Creates a temporary file URL for sharing
    /// - Parameters:
    ///   - image: The image to share
    ///   - options: Export options
    /// - Returns: URL to the temporary file
    public func createTemporaryFile(
        for image: PlatformImage,
        options: ExportOptions = .default,
        filename: String = "VibeShot"
    ) async throws -> URL {
        let result = try await export(image: image, options: options)

        let tempDirectory = FileManager.default.temporaryDirectory
        let fileURL = tempDirectory.appendingPathComponent("\(filename).\(options.format.fileExtension)")

        do {
            try result.data.write(to: fileURL)
        } catch {
            throw ExportError.fileWriteFailed(error)
        }

        return fileURL
    }

    // MARK: - Private Methods

    private func scaleImageIfNeeded(
        _ cgImage: CGImage,
        options: ExportOptions,
        originalSize: CGSize
    ) async throws -> CGImage {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)

        // Apply the explicit export scale (e.g. 1x/2x/3x from the export UI)…
        var scale = max(options.scale, 0.01)

        // …then clamp to the max dimension constraint if one is set.
        if let maxDimension = options.maxDimension {
            let maxCurrent = max(width * scale, height * scale)
            if maxCurrent > maxDimension {
                scale *= maxDimension / maxCurrent
            }
        }

        guard abs(scale - 1.0) > 0.001 else { return cgImage }

        let newWidth = max(1, Int((width * scale).rounded()))
        let newHeight = max(1, Int((height * scale).rounded()))

        guard let context = CGContext(
            data: nil,
            width: newWidth,
            height: newHeight,
            bitsPerComponent: 8,
            bytesPerRow: newWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw ExportError.encodingFailed
        }

        context.interpolationQuality = .high
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: newWidth, height: newHeight))

        guard let scaledImage = context.makeImage() else {
            throw ExportError.encodingFailed
        }

        return scaledImage
    }

    private func encodeImage(
        _ cgImage: CGImage,
        format: ExportFormat,
        quality: CGFloat
    ) throws -> Data {
        let data = NSMutableData()

        guard let destination = CGImageDestinationCreateWithData(
            data as CFMutableData,
            format.utType.identifier as CFString,
            1,
            nil
        ) else {
            throw ExportError.destinationCreationFailed
        }

        var properties: [CFString: Any] = [:]

        switch format {
        case .jpeg:
            properties[kCGImageDestinationLossyCompressionQuality] = quality
        case .heic:
            properties[kCGImageDestinationLossyCompressionQuality] = quality
        case .png:
            // PNG doesn't use lossy compression
            break
        }

        CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)

        guard CGImageDestinationFinalize(destination) else {
            throw ExportError.encodingFailed
        }

        return data as Data
    }
}

// MARK: - ExportFormat Extensions

extension ExportFormat {
    var utType: UTType {
        switch self {
        case .png: return .png
        case .jpeg: return .jpeg
        case .heic: return .heic
        }
    }

    #if canImport(AppKit)
    var pasteboardType: NSPasteboard.PasteboardType {
        switch self {
        case .png: return .png
        case .jpeg: return NSPasteboard.PasteboardType(rawValue: "public.jpeg")
        case .heic: return NSPasteboard.PasteboardType(rawValue: "public.heic")
        }
    }
    #endif
}
