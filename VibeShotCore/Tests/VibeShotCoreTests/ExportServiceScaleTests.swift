import XCTest
import CoreGraphics
@testable import VibeShotCore

/// Tests for the export scale pipeline (ExportOptions.scale was previously
/// exposed in the UI but never applied by the encoder).
final class ExportServiceScaleTests: XCTestCase {

    private func makeTestImage(width: Int, height: Int) -> PlatformImage {
        let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let cgImage = context.makeImage()!
        #if canImport(UIKit)
        return PlatformImage(cgImage: cgImage)
        #else
        return PlatformImage(cgImage: cgImage, size: NSSize(width: width, height: height))
        #endif
    }

    func testExportAppliesExplicitScale() async throws {
        let service = ExportService()
        let image = makeTestImage(width: 100, height: 50)

        let result = try await service.export(
            image: image,
            options: ExportOptions(format: .png, quality: 1.0, scale: 2.0)
        )

        XCTAssertEqual(result.size.width, 200, accuracy: 1)
        XCTAssertEqual(result.size.height, 100, accuracy: 1)
    }

    func testExportScaleOneKeepsOriginalSize() async throws {
        let service = ExportService()
        let image = makeTestImage(width: 100, height: 50)

        let result = try await service.export(
            image: image,
            options: ExportOptions(format: .png, quality: 1.0, scale: 1.0)
        )

        XCTAssertEqual(result.size.width, 100, accuracy: 0.5)
        XCTAssertEqual(result.size.height, 50, accuracy: 0.5)
    }

    func testExportScaleIsClampedByMaxDimension() async throws {
        let service = ExportService()
        let image = makeTestImage(width: 100, height: 50)

        // 2x would produce 200x100, but maxDimension 150 must win.
        let result = try await service.export(
            image: image,
            options: ExportOptions(format: .png, quality: 1.0, scale: 2.0, maxDimension: 150)
        )

        XCTAssertEqual(result.size.width, 150, accuracy: 1)
        XCTAssertEqual(result.size.height, 75, accuracy: 1)
    }

    func testExportBelowMaxDimensionIsNotUpscaledByConstraint() async throws {
        let service = ExportService()
        let image = makeTestImage(width: 100, height: 50)

        let result = try await service.export(
            image: image,
            options: ExportOptions(format: .png, quality: 1.0, scale: 1.0, maxDimension: 2048)
        )

        XCTAssertEqual(result.size.width, 100, accuracy: 0.5)
        XCTAssertEqual(result.size.height, 50, accuracy: 0.5)
    }
}
