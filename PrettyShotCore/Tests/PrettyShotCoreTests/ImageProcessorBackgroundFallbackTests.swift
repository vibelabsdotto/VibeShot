import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorBackgroundFallbackTests: XCTestCase {

    func testLegacyWallpaperRendersNonUniformGradientBackground() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 120, height: 80),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )

        let document = ScreenshotDocument(originalImage: baseImage)
        document.styling.background = .wallpaper(.mesh1)
        document.styling.padding = EdgePadding(uniform: 30)
        document.styling.shadow = .none
        document.styling.cornerRadius = 0

        let rendered = try await processor.processDocument(document)

        guard let cgImage = rendered.cgImageRepresentation else {
            return XCTFail("Expected rendered image")
        }

        let topLeft = try pixel(in: cgImage, x: 5, y: 5)
        let bottomRight = try pixel(in: cgImage, x: cgImage.width - 6, y: cgImage.height - 6)

        XCTAssertNotEqual(topLeft, bottomRight)
    }

    private struct RGBA: Equatable {
        let r: UInt8
        let g: UInt8
        let b: UInt8
        let a: UInt8
    }

    private func pixel(in image: CGImage, x: Int, y: Int) throws -> RGBA {
        guard x >= 0, y >= 0, x < image.width, y < image.height else {
            throw makeTestError("Pixel coordinate out of bounds")
        }

        let bytesPerRow = image.width * 4
        var data = Data(count: image.height * bytesPerRow)

        data.withUnsafeMutableBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress,
                  let context = CGContext(
                    data: baseAddress,
                    width: image.width,
                    height: image.height,
                    bitsPerComponent: 8,
                    bytesPerRow: bytesPerRow,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }

        let index = y * bytesPerRow + x * 4
        return RGBA(
            r: data[index],
            g: data[index + 1],
            b: data[index + 2],
            a: data[index + 3]
        )
    }

    private func makeSolidImage(size: CGSize, color: CGColor) -> PlatformImage {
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

        context.setFillColor(color)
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

    private func makeTestError(_ message: String) -> NSError {
        NSError(domain: "ImageProcessorBackgroundFallbackTests", code: 1, userInfo: [
            NSLocalizedDescriptionKey: message
        ])
    }
}
