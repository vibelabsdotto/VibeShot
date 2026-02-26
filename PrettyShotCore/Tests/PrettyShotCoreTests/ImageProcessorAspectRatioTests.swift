import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorAspectRatioTests: XCTestCase {

    func testProcessDocumentAppliesSquareFormatByExpandingCanvas() async throws {
        let processor = ImageProcessor()
        let image = makeSolidImage(size: CGSize(width: 120, height: 80))
        let document = ScreenshotDocument(originalImage: image)
        document.styling.padding = .none
        document.styling.shadow = .none
        document.styling.aspectRatio = .square

        let result = try await processor.processDocument(document)

        XCTAssertEqual(result.size.width, 120, accuracy: 0.001)
        XCTAssertEqual(result.size.height, 120, accuracy: 0.001)
    }

    func testProcessDocumentAppliesThreeByFourFormatByExpandingHeight() async throws {
        let processor = ImageProcessor()
        let image = makeSolidImage(size: CGSize(width: 160, height: 90))
        let document = ScreenshotDocument(originalImage: image)
        document.styling.padding = .none
        document.styling.shadow = .none
        document.styling.aspectRatio = .portrait3x4

        let result = try await processor.processDocument(document)

        XCTAssertEqual(result.size.width, 160, accuracy: 0.001)
        XCTAssertEqual(result.size.height, 214, accuracy: 0.001)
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
