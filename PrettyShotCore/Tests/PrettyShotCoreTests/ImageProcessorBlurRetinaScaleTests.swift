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

final class ImageProcessorBlurRetinaScaleTests: XCTestCase {

    func testBlurScalesSourceFrameFromPointsToPixels() async throws {
        #if canImport(AppKit)
        let processor = ImageProcessor()
        let pointSize = CGSize(width: 200, height: 150)
        let pixelSize = CGSize(width: 400, height: 300)
        let baseImage = makePatternImage(pixelSize: pixelSize, displaySize: pointSize)
        let blurFrame = CGRect(x: 48, y: 18, width: 66, height: 34)
        let properties = AnnotationProperties(blurRadius: 10)
        let annotation = Annotation(
            type: .blur,
            frame: blurFrame,
            color: .red,
            properties: properties
        )

        let actual = try await processor.applyAnnotation(annotation, to: baseImage)

        let destinationFrame = flipY(blurFrame, imageHeight: pointSize.height)
        let expected = try renderBlurReference(
            baseImage: baseImage,
            sourceFrameInPoints: blurFrame,
            destinationFrame: destinationFrame,
            imageSizeInPoints: pointSize,
            blurRadius: properties.blurRadius,
            scaleSourceToPixels: true
        )
        let previousBehavior = try renderBlurReference(
            baseImage: baseImage,
            sourceFrameInPoints: blurFrame,
            destinationFrame: destinationFrame,
            imageSizeInPoints: pointSize,
            blurRadius: properties.blurRadius,
            scaleSourceToPixels: false
        )

        XCTAssertTrue(imagesEqual(actual, expected))
        XCTAssertFalse(imagesEqual(actual, previousBehavior))
        #else
        throw XCTSkip("Retina point/pixel drift test is macOS-specific")
        #endif
    }

    private func renderBlurReference(
        baseImage: PlatformImage,
        sourceFrameInPoints: CGRect,
        destinationFrame: CGRect,
        imageSizeInPoints: CGSize,
        blurRadius: CGFloat,
        scaleSourceToPixels: Bool
    ) throws -> PlatformImage {
        guard let originalCG = baseImage.cgImageRepresentation else {
            throw makeTestError("Failed to get CGImage representation")
        }

        let outputWidth = Int(imageSizeInPoints.width)
        let outputHeight = Int(imageSizeInPoints.height)
        guard outputWidth > 0, outputHeight > 0 else {
            throw makeTestError("Invalid output size")
        }

        guard let context = CGContext(
            data: nil,
            width: outputWidth,
            height: outputHeight,
            bitsPerComponent: 8,
            bytesPerRow: outputWidth * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            throw makeTestError("Failed to create output context")
        }

        context.draw(
            originalCG,
            in: CGRect(x: 0, y: 0, width: imageSizeInPoints.width, height: imageSizeInPoints.height)
        )

        let cropSourceRect: CGRect
        if scaleSourceToPixels {
            let scaleX = CGFloat(originalCG.width) / imageSizeInPoints.width
            let scaleY = CGFloat(originalCG.height) / imageSizeInPoints.height
            cropSourceRect = CGRect(
                x: sourceFrameInPoints.minX * scaleX,
                y: sourceFrameInPoints.minY * scaleY,
                width: sourceFrameInPoints.width * scaleX,
                height: sourceFrameInPoints.height * scaleY
            )
        } else {
            cropSourceRect = sourceFrameInPoints
        }

        let cropBounds = CGRect(
            x: 0,
            y: 0,
            width: CGFloat(originalCG.width),
            height: CGFloat(originalCG.height)
        )
        let cropRect = clampedIntegralCropRect(cropSourceRect, bounds: cropBounds)
        if !cropRect.isEmpty, let cropped = originalCG.cropping(to: cropRect) {
            let gaussianRadius = BlurCalibration.exportGaussianRadius(from: blurRadius)
            let blurredCGImage = try blurWithCoreImage(cropped, blurRadius: gaussianRadius)
            context.draw(blurredCGImage, in: destinationFrame)
        }

        guard let finalCG = context.makeImage() else {
            throw makeTestError("Failed to create final image")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: finalCG)
        #else
        return NSImage(cgImage: finalCG, size: imageSizeInPoints)
        #endif
    }

    private func makePatternImage(pixelSize: CGSize, displaySize: CGSize) -> PlatformImage {
        let width = Int(pixelSize.width)
        let height = Int(pixelSize.height)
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

        let tile = 24
        for y in stride(from: 0, to: height, by: tile) {
            for x in stride(from: 0, to: width, by: tile) {
                let blockX = (x / tile) % 3
                let blockY = (y / tile) % 3
                let red = CGFloat(blockX) / 2
                let green = CGFloat(blockY) / 2
                let blue = CGFloat((blockX + blockY) % 3) / 2
                context.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
                context.fill(CGRect(x: x, y: y, width: tile, height: tile))
            }
        }

        guard let cgImage = context.makeImage() else {
            fatalError("Failed to create pattern CGImage")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #else
        return NSImage(cgImage: cgImage, size: displaySize)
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
            x: frame.minX,
            y: imageHeight - frame.minY - frame.height,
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

    private func makeTestError(_ message: String) -> NSError {
        NSError(
            domain: "ImageProcessorBlurRetinaScaleTests",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }
}
