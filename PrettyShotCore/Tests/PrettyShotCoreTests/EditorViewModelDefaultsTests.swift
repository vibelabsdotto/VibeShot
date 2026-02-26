import XCTest
import CoreGraphics
@testable import PrettyShotCore

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

@MainActor
final class EditorViewModelDefaultsTests: XCTestCase {
    func testInitLoadsPersistedStrokeWidth() {
        let store = InMemoryEditorDefaultsStore(
            defaults: EditorDefaults(
                strokeWidth: 13,
                padding: .small
            )
        )

        let viewModel = EditorViewModel(defaultsStore: store)

        XCTAssertEqual(viewModel.annotationProperties.strokeWidth, 13)
    }

    func testLoadScreenshotAppliesPersistedPadding() async {
        let store = InMemoryEditorDefaultsStore(
            defaults: EditorDefaults(
                strokeWidth: 4,
                padding: .large
            )
        )
        let viewModel = EditorViewModel(defaultsStore: store)

        await viewModel.loadScreenshot(makeSolidImage(size: CGSize(width: 30, height: 30)))

        XCTAssertEqual(viewModel.document?.styling.padding, .large)
    }

    func testUpdateStrokeWidthPersistsNewValue() {
        let store = InMemoryEditorDefaultsStore()
        let viewModel = EditorViewModel(defaultsStore: store)

        viewModel.updateStrokeWidth(9)

        XCTAssertEqual(viewModel.annotationProperties.strokeWidth, 9)
        XCTAssertEqual(store.defaults.strokeWidth, 9)
    }

    func testUpdatePaddingPersistsNewValue() async {
        let store = InMemoryEditorDefaultsStore()
        let viewModel = EditorViewModel(defaultsStore: store)

        await viewModel.loadScreenshot(makeSolidImage(size: CGSize(width: 30, height: 30)))
        viewModel.updatePadding(.large)

        XCTAssertEqual(store.defaults.padding, .large)
    }

    private func makeSolidImage(size: CGSize) -> PlatformImage {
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
            fatalError("Failed to create CGContext")
        }

        context.setFillColor(CGColor(red: 0.8, green: 0.8, blue: 0.8, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))

        guard let cgImage = context.makeImage() else {
            fatalError("Failed to create CGImage")
        }

        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #else
        return NSImage(cgImage: cgImage, size: size)
        #endif
    }
}

private final class InMemoryEditorDefaultsStore: EditorDefaultsStoring {
    var defaults: EditorDefaults

    init(defaults: EditorDefaults = EditorDefaults()) {
        self.defaults = defaults
    }

    func loadDefaults() -> EditorDefaults {
        defaults
    }

    func saveStrokeWidth(_ strokeWidth: CGFloat) {
        defaults.strokeWidth = strokeWidth
    }

    func savePadding(_ padding: EdgePadding) {
        defaults.padding = padding
    }
}
