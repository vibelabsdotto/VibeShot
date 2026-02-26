import XCTest
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

final class ImageProcessorBlurRegionTests: XCTestCase {

    func testBlurUsesUnflippedAnnotationFrameAsSourceRegion() async throws {
        let processor = ImageProcessor()
        let imageSize = CGSize(width: 180, height: 140)
        let baseImage = makeTwoToneImage(size: imageSize)
        let blurFrame = CGRect(x: 24, y: 12, width: 90, height: 32)
        let properties = AnnotationProperties(blurRadius: 10)
        let annotation = Annotation(
            type: .blur,
            frame: blurFrame,
            color: .red,
            properties: properties
        )

        let actual = try await processor.applyAnnotation(annotation, to: baseImage)

        let destinationFrame = flipY(blurFrame, imageHeight: imageSize.height)
        let expected = try renderBlurReference(
            baseImage: baseImage,
            sourceFrame: blurFrame,
            destinationFrame: destinationFrame,
            blurRadius: properties.blurRadius
        )
        let previousBehavior = try renderBlurReference(
            baseImage: baseImage,
            sourceFrame: destinationFrame,
            destinationFrame: destinationFrame,
            blurRadius: properties.blurRadius
        )

        XCTAssertTrue(imagesEqual(actual, expected))
        XCTAssertFalse(imagesEqual(actual, previousBehavior))
    }

    func testBlurClampsOutOfBoundsSourceFrameAndStillAppliesBlur() async throws {
        let processor = ImageProcessor()
        let imageSize = CGSize(width: 180, height: 140)
        let baseImage = makeTwoToneImage(size: imageSize)
        let blurFrame = CGRect(x: 100, y: 20, width: 100, height: 80)
        let properties = AnnotationProperties(blurRadius: 10)
        let annotation = Annotation(
            type: .blur,
            frame: blurFrame,
            color: .red,
            properties: properties
        )

        let actual = try await processor.applyAnnotation(annotation, to: baseImage)

        let destinationFrame = flipY(blurFrame, imageHeight: imageSize.height)
        let expected = try renderBlurReference(
            baseImage: baseImage,
            sourceFrame: blurFrame,
            destinationFrame: destinationFrame,
            blurRadius: properties.blurRadius
        )

        XCTAssertTrue(imagesEqual(actual, expected))
        XCTAssertFalse(imagesEqual(actual, baseImage))
    }

    private func renderBlurReference(
        baseImage: PlatformImage,
        sourceFrame: CGRect,
        destinationFrame: CGRect,
        blurRadius: CGFloat
    ) throws -> PlatformImage {
        guard let originalCG = baseImage.cgImageRepresentation else {
            throw makeTestError("Failed to create CGImage from base image")
        }

        let width = originalCG.width
        let height = originalCG.height
        let bounds = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            throw makeTestError("Failed to create graphics context")
        }

        context.draw(originalCG, in: bounds)

        let cropRect = clampedIntegralCropRect(sourceFrame, bounds: bounds)
        if !cropRect.isEmpty, let cropped = originalCG.cropping(to: cropRect) {
            let gaussianRadius = BlurCalibration.exportGaussianRadius(from: blurRadius)
            let blurredCGImage = try blurWithCoreImage(cropped, blurRadius: gaussianRadius)
            context.draw(blurredCGImage, in: destinationFrame)
        }

        guard let result = context.makeImage() else {
            throw makeTestError("Failed to create final reference image")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: result)
        #else
        return NSImage(cgImage: result, size: baseImage.size)
        #endif
    }

    private func clampedIntegralCropRect(_ rect: CGRect, bounds: CGRect) -> CGRect {
        let clampedRect = rect.standardized.intersection(bounds)
        guard !clampedRect.isNull, !clampedRect.isEmpty else {
            return .zero
        }

        let integralRect = clampedRect.integral.intersection(bounds)
        guard !integralRect.isNull, !integralRect.isEmpty else {
            return .zero
        }

        return integralRect
    }

    private func blurWithCoreImage(_ image: CGImage, blurRadius: CGFloat) throws -> CGImage {
        let inputImage = CIImage(cgImage: image)
        let filter = CIFilter.gaussianBlur()
        filter.inputImage = inputImage.clampedToExtent()
        filter.radius = Float(blurRadius)

        let ciContext = CIContext()
        guard let outputImage = filter.outputImage?.cropped(to: inputImage.extent),
              let blurredImage = ciContext.createCGImage(outputImage, from: inputImage.extent) else {
            throw makeTestError("Failed to create blurred CGImage")
        }

        return blurredImage
    }

    private func flipY(_ frame: CGRect, imageHeight: CGFloat) -> CGRect {
        CGRect(
            x: frame.origin.x,
            y: imageHeight - frame.origin.y - frame.height,
            width: frame.width,
            height: frame.height
        )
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

    private func makeTwoToneImage(size: CGSize) -> PlatformImage {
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

        context.setFillColor(CGColor(red: 0.0, green: 0.2, blue: 1.0, alpha: 1.0))
        context.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height / 2)))
        context.setFillColor(CGColor(red: 1.0, green: 0.95, blue: 0.0, alpha: 1.0))
        context.fill(
            CGRect(
                x: 0,
                y: CGFloat(height / 2),
                width: CGFloat(width),
                height: CGFloat(height / 2)
            )
        )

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
        NSError(domain: "ImageProcessorBlurRegionTests", code: 1, userInfo: [
            NSLocalizedDescriptionKey: message
        ])
    }
}
