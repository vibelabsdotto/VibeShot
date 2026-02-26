import XCTest
@testable import PrettyShotCore

#if canImport(AppKit)
import AppKit

final class ImageUtilitiesPasteboardTests: XCTestCase {

    @MainActor
    func testImageFromPasteboardReadsCommonRasterTypes() throws {
        let image = makeTestImage()
        let bitmap = try XCTUnwrap(bitmapRep(from: image))
        let tiffData = try XCTUnwrap(image.tiffRepresentation)

        let cases: [(NSPasteboard.PasteboardType, Data?)] = [
            (.tiff, bitmap.representation(using: .tiff, properties: [:])),
            (.png, bitmap.representation(using: .png, properties: [:])),
            (NSPasteboard.PasteboardType(rawValue: "public.jpeg"), bitmap.representation(using: .jpeg, properties: [:])),
            // HEIC encoder is not always available in test runners; keep type coverage with image payload.
            (NSPasteboard.PasteboardType(rawValue: "public.heic"), tiffData)
        ]

        var testedAtLeastOneType = false

        for (pasteboardType, data) in cases {
            let pasteboard = makeIsolatedPasteboard()
            pasteboard.clearContents()

            guard let data else { continue }

            testedAtLeastOneType = true
            XCTAssertTrue(pasteboard.setData(data, forType: pasteboardType))
            XCTAssertNotNil(ImageUtilities.imageFromPasteboard(pasteboard))
            XCTAssertTrue(ImageUtilities.clipboardHasImage(in: pasteboard))
        }

        XCTAssertTrue(testedAtLeastOneType)
    }

    @MainActor
    func testImageFromPasteboardReadsImageFileURL() throws {
        let image = makeTestImage()
        let pngData = try XCTUnwrap(pngData(from: image))

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("png")
        try pngData.write(to: tempURL)
        defer { try? FileManager.default.removeItem(at: tempURL) }

        let pasteboard = makeIsolatedPasteboard()
        pasteboard.clearContents()

        XCTAssertTrue(pasteboard.writeObjects([tempURL as NSURL]))
        XCTAssertNotNil(ImageUtilities.imageFromPasteboard(pasteboard))
        XCTAssertTrue(ImageUtilities.clipboardHasImage(in: pasteboard))
    }

    private func makeIsolatedPasteboard() -> NSPasteboard {
        NSPasteboard(name: NSPasteboard.Name("prettyshot.tests.\(UUID().uuidString)"))
    }

    private func makeTestImage() -> NSImage {
        let size = NSSize(width: 24, height: 24)
        let image = NSImage(size: size)
        image.lockFocus()
        NSColor.systemOrange.setFill()
        NSBezierPath(rect: NSRect(origin: .zero, size: size)).fill()
        image.unlockFocus()
        return image
    }

    private func bitmapRep(from image: NSImage) -> NSBitmapImageRep? {
        guard let tiffData = image.tiffRepresentation else { return nil }
        return NSBitmapImageRep(data: tiffData)
    }

    private func pngData(from image: NSImage) -> Data? {
        bitmapRep(from: image)?.representation(using: .png, properties: [:])
    }
}
#endif
