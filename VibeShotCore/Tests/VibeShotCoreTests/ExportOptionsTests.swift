import XCTest
import CoreGraphics
@testable import VibeShotCore

final class ExportOptionsTests: XCTestCase {

    func testQualityIsClampedToUnitRange() {
        XCTAssertEqual(ExportOptions(quality: 2.0).quality, 1.0)
        XCTAssertEqual(ExportOptions(quality: -1.0).quality, 0.0)
        XCTAssertEqual(ExportOptions(quality: 0.5).quality, 0.5)
    }

    func testDefaultExportOptionsUse2xScale() {
        // The export UI advertises 1x/2x/3x; the default must match the UI default.
        XCTAssertEqual(ExportOptions.default.scale, 2.0)
    }

    func testStylingOptionsDefaultShowsWatermark() {
        // Pins the product decision: watermark is ON by default and user-toggleable.
        XCTAssertTrue(StylingOptions().showWatermark)
    }
}
