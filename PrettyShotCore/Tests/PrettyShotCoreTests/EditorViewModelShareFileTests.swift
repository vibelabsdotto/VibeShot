import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@MainActor
final class EditorViewModelShareFileTests: XCTestCase {
    func testCreateShareFileCreatesTemporaryFileWithMatchingExtension() async throws {
        let viewModel = EditorViewModel()
        let image = makeSolidImage(size: CGSize(width: 48, height: 48))
        await viewModel.loadScreenshot(image)

        var createdURLs: [URL] = []
        defer {
            for url in createdURLs {
                try? FileManager.default.removeItem(at: url)
            }
        }

        for format in ExportFormat.allCases {
            let options = ExportOptions(format: format, quality: 0.9, scale: 1.0)
            let shareURL = try await viewModel.createShareFile(options: options)
            createdURLs.append(shareURL)

            XCTAssertEqual(shareURL.pathExtension, format.fileExtension)
            XCTAssertEqual(
                shareURL.deletingLastPathComponent().standardizedFileURL,
                FileManager.default.temporaryDirectory.standardizedFileURL
            )
            XCTAssertTrue(FileManager.default.fileExists(atPath: shareURL.path))
            XCTAssertFalse((try Data(contentsOf: shareURL)).isEmpty)
        }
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
            fatalError("Failed to create CGContext")
        }

        context.setFillColor(CGColor(red: 0.2, green: 0.5, blue: 0.8, alpha: 1.0))
        context.fill(CGRect(origin: .zero, size: size))

        guard let cgImage = context.makeImage() else {
            fatalError("Failed to create CGImage")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #elseif canImport(AppKit)
        return NSImage(cgImage: cgImage, size: size)
        #endif
    }
}
