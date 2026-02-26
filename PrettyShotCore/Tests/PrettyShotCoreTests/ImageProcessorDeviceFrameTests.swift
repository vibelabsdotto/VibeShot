import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorDeviceFrameTests: XCTestCase {

    func testProcessDocumentAppliesDeviceFrameDimensions() async throws {
        let processor = ImageProcessor()
        let originalSize = CGSize(width: 400, height: 842)
        let image = makeSolidImage(size: originalSize)
        let document = ScreenshotDocument(originalImage: image)
        document.styling.deviceFrame = DeviceFrame(type: .iPhone15Pro)
        document.styling.padding = .none
        document.styling.shadow = .none

        let result = try await processor.processDocument(document)

        guard let metadata = DeviceFrameService.metadata(for: .iPhone15Pro) else {
            return XCTFail("Expected iPhone 15 Pro metadata")
        }

        XCTAssertEqual(result.size.width, metadata.frameSize.width, accuracy: 0.001)
        XCTAssertEqual(result.size.height, metadata.frameSize.height, accuracy: 0.001)
    }

    private func makeSolidImage(size: CGSize) -> PlatformImage {
        let width = Int(size.width)
        let height = Int(size.height)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        ) else {
            fatalError("Failed to create test context")
        }

        context.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))

        guard let cgImage = context.makeImage() else {
            fatalError("Failed to create CGImage for tests")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #else
        return NSImage(cgImage: cgImage, size: size)
        #endif
    }
}
