import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorLineArrowDirectionTests: XCTestCase {

    func testLineRenderingUsesDirectionalPointsWhenProvided() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 200, height: 200),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )
        let frame = CGRect(x: 20, y: 20, width: 160, height: 160)
        let props = AnnotationProperties(strokeWidth: 6)

        let withDirectionalPoints = Annotation(
            type: .line,
            frame: frame,
            color: .red,
            properties: props,
            startPoint: CGPoint(x: 20, y: 180),
            endPoint: CGPoint(x: 180, y: 20)
        )
        let fallbackFrameOnly = Annotation(
            type: .line,
            frame: frame,
            color: .red,
            properties: props
        )

        let renderedWithPoints = try await processor.applyAnnotation(withDirectionalPoints, to: baseImage)
        let renderedFallback = try await processor.applyAnnotation(fallbackFrameOnly, to: baseImage)

        XCTAssertFalse(imagesEqual(renderedWithPoints, renderedFallback))
    }

    func testArrowRenderingUsesDirectionalPointsWhenProvided() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 220, height: 220),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )
        let frame = CGRect(x: 20, y: 20, width: 180, height: 180)
        let props = AnnotationProperties(strokeWidth: 6, arrowHeadSize: 28)

        let withDirectionalPoints = Annotation(
            type: .arrow,
            frame: frame,
            color: .blue,
            properties: props,
            startPoint: CGPoint(x: 200, y: 200),
            endPoint: CGPoint(x: 20, y: 20)
        )
        let fallbackFrameOnly = Annotation(
            type: .arrow,
            frame: frame,
            color: .blue,
            properties: props
        )

        let renderedWithPoints = try await processor.applyAnnotation(withDirectionalPoints, to: baseImage)
        let renderedFallback = try await processor.applyAnnotation(fallbackFrameOnly, to: baseImage)

        XCTAssertFalse(imagesEqual(renderedWithPoints, renderedFallback))
    }

    func testLineFallbackMatchesMinToMaxFrameDirection() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 220, height: 220),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )
        let frame = CGRect(x: 30, y: 50, width: 140, height: 90)
        let props = AnnotationProperties(strokeWidth: 6)

        let directional = Annotation(
            type: .line,
            frame: frame,
            color: .green,
            properties: props,
            startPoint: CGPoint(x: frame.minX, y: frame.minY),
            endPoint: CGPoint(x: frame.maxX, y: frame.maxY)
        )
        let fallbackFrameOnly = Annotation(
            type: .line,
            frame: frame,
            color: .green,
            properties: props
        )

        let renderedDirectional = try await processor.applyAnnotation(directional, to: baseImage)
        let renderedFallback = try await processor.applyAnnotation(fallbackFrameOnly, to: baseImage)

        XCTAssertTrue(imagesEqual(renderedDirectional, renderedFallback))
    }

    func testArrowFallbackMatchesMinToMaxFrameDirection() async throws {
        let processor = ImageProcessor()
        let baseImage = makeSolidImage(
            size: CGSize(width: 220, height: 220),
            color: CGColor(red: 1, green: 1, blue: 1, alpha: 1)
        )
        let frame = CGRect(x: 40, y: 40, width: 120, height: 110)
        let props = AnnotationProperties(strokeWidth: 6, arrowHeadSize: 24)

        let directional = Annotation(
            type: .arrow,
            frame: frame,
            color: .orange,
            properties: props,
            startPoint: CGPoint(x: frame.minX, y: frame.minY),
            endPoint: CGPoint(x: frame.maxX, y: frame.maxY)
        )
        let fallbackFrameOnly = Annotation(
            type: .arrow,
            frame: frame,
            color: .orange,
            properties: props
        )

        let renderedDirectional = try await processor.applyAnnotation(directional, to: baseImage)
        let renderedFallback = try await processor.applyAnnotation(fallbackFrameOnly, to: baseImage)

        XCTAssertTrue(imagesEqual(renderedDirectional, renderedFallback))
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
}
