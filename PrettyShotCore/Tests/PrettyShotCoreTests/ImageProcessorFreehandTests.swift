import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorFreehandTests: XCTestCase {
    func testFreehandRenderingChangesPixelsComparedToBaseImage() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 200, height: 200),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )

        let annotation = Annotation(
            type: .freehand,
            frame: CGRect(x: 20, y: 20, width: 160, height: 120),
            color: .red,
            properties: AnnotationProperties(strokeWidth: 4),
            pathPoints: [
                CGPoint(x: 20, y: 30),
                CGPoint(x: 80, y: 100),
                CGPoint(x: 180, y: 150)
            ]
        )

        let rendered = try await processor.applyAnnotation(annotation, to: baseImage)

        XCTAssertFalse(imagesEqual(baseImage, rendered))
    }

    func testFreehandStrokeWidthAffectsRenderedOutput() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 220, height: 220),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )

        let thin = Annotation(
            type: .freehand,
            frame: CGRect(x: 20, y: 20, width: 180, height: 180),
            color: .blue,
            properties: AnnotationProperties(strokeWidth: 2),
            pathPoints: [
                CGPoint(x: 20, y: 20),
                CGPoint(x: 110, y: 180),
                CGPoint(x: 200, y: 40)
            ]
        )
        let thick = Annotation(
            type: .freehand,
            frame: CGRect(x: 20, y: 20, width: 180, height: 180),
            color: .blue,
            properties: AnnotationProperties(strokeWidth: 14),
            pathPoints: [
                CGPoint(x: 20, y: 20),
                CGPoint(x: 110, y: 180),
                CGPoint(x: 200, y: 40)
            ]
        )

        let thinRendered = try await processor.applyAnnotation(thin, to: baseImage)
        let thickRendered = try await processor.applyAnnotation(thick, to: baseImage)

        XCTAssertFalse(imagesEqual(thinRendered, thickRendered))
    }

    private func imagesEqual(_ lhs: PlatformImage, _ rhs: PlatformImage) -> Bool {
        guard let lhsCG = lhs.cgImageRepresentation,
              let rhsCG = rhs.cgImageRepresentation,
              lhsCG.width == rhsCG.width,
              lhsCG.height == rhsCG.height else {
            return false
        }
        return imageData(from: lhsCG) == imageData(from: rhsCG)
    }

    private func imageData(from image: CGImage) -> Data {
        let width = image.width
        let height = image.height
        let bytesPerRow = width * 4
        var data = Data(count: height * bytesPerRow)

        data.withUnsafeMutableBytes { rawBuffer in
            guard let baseAddress = rawBuffer.baseAddress,
                  let context = CGContext(
                    data: baseAddress,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: bytesPerRow,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                return
            }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }

        return data
    }

    private func makeSolidImage(size: CGSize, color: CGColor) -> PlatformImage {
        let width = Int(size.width)
        let height = Int(size.height)
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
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
}
