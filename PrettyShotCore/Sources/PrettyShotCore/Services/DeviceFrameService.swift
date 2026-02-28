import Foundation
import CoreGraphics

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Service for applying device frames to screenshots
public actor DeviceFrameService {

    // MARK: - Types

    public enum DeviceFrameError: Error, LocalizedError, Sendable {
        case frameNotFound(DeviceFrameType)
        case invalidImage
        case renderingFailed

        public var errorDescription: String? {
            switch self {
            case .frameNotFound(let type):
                return "Device frame not found: \(type.displayName)"
            case .invalidImage:
                return "Invalid image provided"
            case .renderingFailed:
                return "Failed to render device frame"
            }
        }
    }

    /// Metadata for a device frame
    public struct FrameMetadata: Sendable {
        public let type: DeviceFrameType
        public let frameSize: CGSize
        public let screenRect: CGRect
        public let cornerRadius: CGFloat
        public let bodyCornerRadius: CGFloat

        public init(
            type: DeviceFrameType,
            frameSize: CGSize,
            screenRect: CGRect,
            cornerRadius: CGFloat,
            bodyCornerRadius: CGFloat = 0
        ) {
            self.type = type
            self.frameSize = frameSize
            self.screenRect = screenRect
            self.cornerRadius = cornerRadius
            self.bodyCornerRadius = bodyCornerRadius
        }
    }

    // MARK: - Properties

    private var frameCache: [String: PlatformImage] = [:]
    private let metadataRegistry: [DeviceFrameType: FrameMetadata]

    // MARK: - Initialization

    public init() {
        self.metadataRegistry = Self.createMetadataRegistry()
    }

    /// Returns static metadata for a frame type without requiring an actor instance.
    public static func metadata(for type: DeviceFrameType) -> FrameMetadata? {
        createMetadataRegistry()[type]
    }

    // MARK: - Public Methods

    /// Applies a device frame to a screenshot
    public func applyFrame(
        to screenshot: PlatformImage,
        frame: DeviceFrame
    ) async throws -> PlatformImage {
        guard let metadata = metadataRegistry[frame.type] else {
            throw DeviceFrameError.frameNotFound(frame.type)
        }

        guard let screenshotCG = screenshot.cgImageRepresentation else {
            throw DeviceFrameError.invalidImage
        }

        let composedImage = try renderFrameComposite(
            screenshot: screenshotCG,
            screenshotSize: screenshot.size,
            metadata: metadata
        )

        return composedImage
    }

    /// Gets metadata for a specific device frame type
    public func getMetadata(for type: DeviceFrameType) -> FrameMetadata? {
        metadataRegistry[type]
    }

    // MARK: - Rendering

    private func renderFrameComposite(
        screenshot: CGImage,
        screenshotSize: CGSize,
        metadata: FrameMetadata
    ) throws -> PlatformImage {
        let frameSize = metadata.frameSize
        let screenRect = metadata.screenRect

        let width = Int(frameSize.width)
        let height = Int(frameSize.height)

        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            throw DeviceFrameError.renderingFailed
        }

        context.setShouldAntialias(true)
        context.setAllowsAntialiasing(true)

        let renderer = Self.renderer(for: metadata.type)

        // 1. Draw device body
        renderer.drawBody(in: context, metadata: metadata)

        // 2. Draw screenshot in screen area
        let scaledScreenRect = CGRect(
            x: screenRect.origin.x,
            y: frameSize.height - screenRect.origin.y - screenRect.height,
            width: screenRect.width,
            height: screenRect.height
        )

        if metadata.cornerRadius > 0 {
            let path = CGPath(
                roundedRect: scaledScreenRect,
                cornerWidth: metadata.cornerRadius,
                cornerHeight: metadata.cornerRadius,
                transform: nil
            )
            context.saveGState()
            context.addPath(path)
            context.clip()
        }

        context.draw(screenshot, in: scaledScreenRect)

        if metadata.cornerRadius > 0 {
            context.restoreGState()
        }

        // 3. Draw overlay elements (title bar dots, etc.)
        renderer.drawOverlay(in: context, metadata: metadata)

        guard let compositeImage = context.makeImage() else {
            throw DeviceFrameError.renderingFailed
        }

        #if canImport(UIKit)
        return UIImage(cgImage: compositeImage)
        #elseif canImport(AppKit)
        return NSImage(cgImage: compositeImage, size: frameSize)
        #endif
    }

    private static func renderer(for type: DeviceFrameType) -> DeviceFrameRenderer {
        switch type {
        case .phone:
            return PhoneFrameRenderer()
        case .mac:
            return MacFrameRenderer()
        }
    }

    // MARK: - Metadata Registry

    private static func createMetadataRegistry() -> [DeviceFrameType: FrameMetadata] {
        var registry: [DeviceFrameType: FrameMetadata] = [:]

        // Phone: slim dark bezel, modern proportions
        registry[.phone] = FrameMetadata(
            type: .phone,
            frameSize: CGSize(width: 440, height: 900),
            screenRect: CGRect(x: 10, y: 10, width: 420, height: 880),
            cornerRadius: 50,
            bodyCornerRadius: 55
        )

        // Mac: title bar + screenshot area
        // Uses a standard width; screenshot is scaled to fit
        registry[.mac] = FrameMetadata(
            type: .mac,
            frameSize: CGSize(width: 1500, height: 970),
            screenRect: CGRect(x: 0, y: 32, width: 1500, height: 938),
            cornerRadius: 10,
            bodyCornerRadius: 10
        )

        return registry
    }
}
