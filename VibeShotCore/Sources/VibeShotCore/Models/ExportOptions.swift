import Foundation
import CoreGraphics

/// Options for exporting the final image
public struct ExportOptions: Sendable, Hashable {
    public var format: ExportFormat
    public var quality: CGFloat
    public var scale: CGFloat
    public var maxDimension: CGFloat?

    public init(
        format: ExportFormat = .png,
        quality: CGFloat = 1.0,
        scale: CGFloat = 2.0,
        maxDimension: CGFloat? = nil
    ) {
        self.format = format
        self.quality = min(1.0, max(0.0, quality))
        self.scale = scale
        self.maxDimension = maxDimension
    }

    public static let `default` = ExportOptions()

    public static let highQualityPNG = ExportOptions(format: .png, quality: 1.0, scale: 2.0)
    public static let webOptimized = ExportOptions(format: .jpeg, quality: 0.8, scale: 1.0)
    public static let socialMedia = ExportOptions(format: .jpeg, quality: 0.9, scale: 2.0, maxDimension: 2048)
}

public enum ExportFormat: String, Sendable, Hashable, CaseIterable {
    case png
    case jpeg
    case heic

    public var displayName: String {
        switch self {
        case .png: return "PNG"
        case .jpeg: return "JPEG"
        case .heic: return "HEIC"
        }
    }

    public var fileExtension: String {
        rawValue
    }

    public var mimeType: String {
        switch self {
        case .png: return "image/png"
        case .jpeg: return "image/jpeg"
        case .heic: return "image/heic"
        }
    }

    public var supportsTransparency: Bool {
        self == .png
    }
}

/// Result of an export operation
public struct ExportResult: Sendable {
    public let data: Data
    public let format: ExportFormat
    public let size: CGSize
    public let fileSize: Int

    public init(data: Data, format: ExportFormat, size: CGSize) {
        self.data = data
        self.format = format
        self.size = size
        self.fileSize = data.count
    }

    public var fileSizeDescription: String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: Int64(fileSize))
    }
}
