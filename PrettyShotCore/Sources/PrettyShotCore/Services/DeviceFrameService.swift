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
        case incompatibleAspectRatio

        public var errorDescription: String? {
            switch self {
            case .frameNotFound(let type):
                return "Device frame not found: \(type.displayName)"
            case .invalidImage:
                return "Invalid image provided"
            case .renderingFailed:
                return "Failed to render device frame"
            case .incompatibleAspectRatio:
                return "Screenshot aspect ratio is incompatible with the selected device frame"
            }
        }
    }

    /// Metadata for a device frame
    public struct FrameMetadata: Sendable {
        public let type: DeviceFrameType
        public let frameSize: CGSize
        public let screenRect: CGRect // Where the screenshot goes within the frame
        public let cornerRadius: CGFloat
        public let availableColors: [DeviceColor]

        public init(
            type: DeviceFrameType,
            frameSize: CGSize,
            screenRect: CGRect,
            cornerRadius: CGFloat,
            availableColors: [DeviceColor]
        ) {
            self.type = type
            self.frameSize = frameSize
            self.screenRect = screenRect
            self.cornerRadius = cornerRadius
            self.availableColors = availableColors
        }
    }

    // MARK: - Properties

    private var frameCache: [String: PlatformImage] = [:]
    private let metadataRegistry: [DeviceFrameType: FrameMetadata]

    // MARK: - Initialization

    public init() {
        // Initialize with device frame metadata
        self.metadataRegistry = Self.createMetadataRegistry()
    }

    /// Returns static metadata for a frame type without requiring an actor instance.
    public static func metadata(for type: DeviceFrameType) -> FrameMetadata? {
        createMetadataRegistry()[type]
    }

    // MARK: - Public Methods

    /// Applies a device frame to a screenshot
    /// - Parameters:
    ///   - screenshot: The screenshot image
    ///   - frame: The device frame configuration
    /// - Returns: The screenshot with the device frame applied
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

        // Create the composite image
        let composedImage = try renderFrameComposite(
            screenshot: screenshotCG,
            screenshotSize: screenshot.size,
            metadata: metadata,
            color: frame.color
        )

        return composedImage
    }

    /// Gets metadata for a specific device frame type
    public func getMetadata(for type: DeviceFrameType) -> FrameMetadata? {
        metadataRegistry[type]
    }

    /// Returns all available frame types for a given category
    public func availableFrames(category: DeviceCategory) -> [DeviceFrameType] {
        DeviceFrameType.allCases.filter { type in
            switch category {
            case .phone: return type.isPhone
            case .tablet: return type.isTablet
            case .mac: return type.isMac
            case .all: return true
            }
        }
    }

    /// Checks if a screenshot's aspect ratio is compatible with a frame
    public func isCompatible(
        screenshotSize: CGSize,
        with frameType: DeviceFrameType
    ) -> Bool {
        guard let metadata = metadataRegistry[frameType] else {
            return false
        }

        let screenshotRatio = screenshotSize.width / screenshotSize.height
        let frameRatio = metadata.screenRect.width / metadata.screenRect.height

        // Allow some tolerance for aspect ratio comparison
        let tolerance: CGFloat = 0.1
        return abs(screenshotRatio - frameRatio) < tolerance
    }

    /// Suggests compatible device frames for a given screenshot size
    public func suggestFrames(for screenshotSize: CGSize) -> [DeviceFrameType] {
        DeviceFrameType.allCases.filter { type in
            isCompatible(screenshotSize: screenshotSize, with: type)
        }
    }

    // MARK: - Private Methods

    private func renderFrameComposite(
        screenshot: CGImage,
        screenshotSize: CGSize,
        metadata: FrameMetadata,
        color: DeviceColor
    ) throws -> PlatformImage {
        let frameSize = metadata.frameSize
        let screenRect = metadata.screenRect

        // Create context for the final image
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

        // Draw device frame background (simplified - would use actual frame assets)
        drawDeviceFrameBackground(in: context, metadata: metadata, color: color)

        // Draw the screenshot in the screen area
        let scaledScreenRect = CGRect(
            x: screenRect.origin.x,
            y: frameSize.height - screenRect.origin.y - screenRect.height,
            width: screenRect.width,
            height: screenRect.height
        )

        // Apply corner radius to screenshot if needed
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

        // Draw device frame overlay (bezels, buttons, etc.)
        drawDeviceFrameOverlay(in: context, metadata: metadata, color: color)

        guard let compositeImage = context.makeImage() else {
            throw DeviceFrameError.renderingFailed
        }

        #if canImport(UIKit)
        return UIImage(cgImage: compositeImage)
        #elseif canImport(AppKit)
        return NSImage(cgImage: compositeImage, size: frameSize)
        #endif
    }

    private func drawDeviceFrameBackground(
        in context: CGContext,
        metadata: FrameMetadata,
        color: DeviceColor
    ) {
        // This is a simplified placeholder - actual implementation would use
        // pre-rendered device frame assets
        let frameColor = deviceFrameColor(for: color)
        context.setFillColor(frameColor)

        let frameRect = CGRect(origin: .zero, size: metadata.frameSize)
        let cornerRadius: CGFloat = metadata.type.isPhone ? 40 : 20

        let path = CGPath(
            roundedRect: frameRect,
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )
        context.addPath(path)
        context.fillPath()
    }

    private func drawDeviceFrameOverlay(
        in context: CGContext,
        metadata: FrameMetadata,
        color: DeviceColor
    ) {
        // Draw additional frame elements like Dynamic Island, notch, buttons, etc.
        // This would be customized per device type

        if metadata.type.isPhone {
            drawPhoneElements(in: context, metadata: metadata)
        } else if metadata.type.isMac {
            drawMacElements(in: context, metadata: metadata)
        }
    }

    private func drawPhoneElements(in context: CGContext, metadata: FrameMetadata) {
        // Draw Dynamic Island for supported models
        if metadata.type == .iPhone15Pro || metadata.type == .iPhone14Pro {
            let islandWidth: CGFloat = 126
            let islandHeight: CGFloat = 37
            let islandX = (metadata.frameSize.width - islandWidth) / 2
            let islandY = metadata.frameSize.height - metadata.screenRect.origin.y - 45

            context.setFillColor(CGColor(gray: 0, alpha: 1))
            let islandRect = CGRect(x: islandX, y: islandY, width: islandWidth, height: islandHeight)
            let islandPath = CGPath(
                roundedRect: islandRect,
                cornerWidth: islandHeight / 2,
                cornerHeight: islandHeight / 2,
                transform: nil
            )
            context.addPath(islandPath)
            context.fillPath()
        }
    }

    private func drawMacElements(in context: CGContext, metadata: FrameMetadata) {
        // Draw notch for MacBook models with notch
        if metadata.type == .macBookPro14 || metadata.type == .macBookPro16 {
            let notchWidth: CGFloat = 180
            let notchHeight: CGFloat = 32
            let notchX = (metadata.frameSize.width - notchWidth) / 2
            let notchY = metadata.frameSize.height - notchHeight

            context.setFillColor(CGColor(gray: 0, alpha: 1))
            let notchRect = CGRect(x: notchX, y: notchY, width: notchWidth, height: notchHeight)
            context.fill(notchRect)
        }
    }

    private func deviceFrameColor(for color: DeviceColor) -> CGColor {
        switch color {
        case .default, .spaceGray:
            return CGColor(red: 0.2, green: 0.2, blue: 0.22, alpha: 1)
        case .silver:
            return CGColor(red: 0.85, green: 0.85, blue: 0.87, alpha: 1)
        case .gold:
            return CGColor(red: 0.9, green: 0.85, blue: 0.75, alpha: 1)
        case .black:
            return CGColor(red: 0.1, green: 0.1, blue: 0.1, alpha: 1)
        case .white:
            return CGColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1)
        case .blue:
            return CGColor(red: 0.4, green: 0.5, blue: 0.7, alpha: 1)
        case .pink:
            return CGColor(red: 0.95, green: 0.75, blue: 0.8, alpha: 1)
        }
    }

    // MARK: - Metadata Registry

    private static func createMetadataRegistry() -> [DeviceFrameType: FrameMetadata] {
        var registry: [DeviceFrameType: FrameMetadata] = [:]

        // iPhone 15 Pro
        registry[.iPhone15Pro] = FrameMetadata(
            type: .iPhone15Pro,
            frameSize: CGSize(width: 440, height: 882),
            screenRect: CGRect(x: 20, y: 20, width: 400, height: 842),
            cornerRadius: 55,
            availableColors: [.default, .black, .white, .blue]
        )

        // iPhone 15
        registry[.iPhone15] = FrameMetadata(
            type: .iPhone15,
            frameSize: CGSize(width: 440, height: 882),
            screenRect: CGRect(x: 20, y: 20, width: 400, height: 842),
            cornerRadius: 55,
            availableColors: [.default, .black, .blue, .pink]
        )

        // MacBook Pro 16"
        registry[.macBookPro16] = FrameMetadata(
            type: .macBookPro16,
            frameSize: CGSize(width: 1728, height: 1117),
            screenRect: CGRect(x: 114, y: 77, width: 1500, height: 1000),
            cornerRadius: 10,
            availableColors: [.spaceGray, .silver]
        )

        // MacBook Pro 14"
        registry[.macBookPro14] = FrameMetadata(
            type: .macBookPro14,
            frameSize: CGSize(width: 1512, height: 982),
            screenRect: CGRect(x: 106, y: 71, width: 1300, height: 867),
            cornerRadius: 10,
            availableColors: [.spaceGray, .silver]
        )

        // Studio Display
        registry[.studioDisplay] = FrameMetadata(
            type: .studioDisplay,
            frameSize: CGSize(width: 1600, height: 1200),
            screenRect: CGRect(x: 50, y: 100, width: 1500, height: 1000),
            cornerRadius: 0,
            availableColors: [.silver]
        )

        // Add more device frames as needed...

        return registry
    }
}

// MARK: - Device Category

public enum DeviceCategory: String, Sendable, CaseIterable {
    case phone
    case tablet
    case mac
    case all

    public var displayName: String {
        switch self {
        case .phone: return "iPhone"
        case .tablet: return "iPad"
        case .mac: return "Mac"
        case .all: return "All Devices"
        }
    }
}
