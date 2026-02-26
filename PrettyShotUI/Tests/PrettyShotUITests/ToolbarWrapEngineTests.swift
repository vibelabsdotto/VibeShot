import XCTest
import CoreGraphics
@testable import PrettyShotUI

final class ToolbarWrapEngineTests: XCTestCase {

    func testRowsWithLargeWidthAreSingleLine() {
        let rows = ToolbarWrapEngine.rows(
            for: [140, 160, 180],
            availableWidth: 600,
            spacing: 12
        )

        XCTAssertEqual(rows, [[0, 1, 2]])
    }

    func testRowsWrapAtMediumWidth() {
        let rows = ToolbarWrapEngine.rows(
            for: [120, 130, 140],
            availableWidth: 280,
            spacing: 10
        )

        XCTAssertEqual(rows, [[0, 1], [2]])
    }

    func testRowsKeepAllItemsInOrderAtVerySmallWidth() {
        let rows = ToolbarWrapEngine.rows(
            for: [150, 110, 130],
            availableWidth: 90,
            spacing: 10
        )

        XCTAssertEqual(rows, [[0], [1], [2]])
        XCTAssertEqual(rows.flatMap { $0 }, [0, 1, 2])
    }

    func testRowsDoNotWrapWhenWidthIsExactFit() {
        let rows = ToolbarWrapEngine.rows(
            for: [100, 100],
            availableWidth: 210,
            spacing: 10
        )

        XCTAssertEqual(rows, [[0, 1]])
    }

    func testSpacingAffectsWrapBreakpoints() {
        let compactSpacingRows = ToolbarWrapEngine.rows(
            for: [100, 100, 100],
            availableWidth: 205,
            spacing: 5
        )
        let looseSpacingRows = ToolbarWrapEngine.rows(
            for: [100, 100, 100],
            availableWidth: 205,
            spacing: 20
        )

        XCTAssertEqual(compactSpacingRows, [[0, 1], [2]])
        XCTAssertEqual(looseSpacingRows, [[0], [1], [2]])
    }
}
