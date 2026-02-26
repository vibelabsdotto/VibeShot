import XCTest
@testable import PrettyShotUI

final class EditorControlStateTests: XCTestCase {
    func testSettingsModeFallsBackToDefaultStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(nil, for: .settings)

        XCTAssertEqual(sanitized, .format)
    }

    func testSettingsModeKeepsSelectedStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(.shadow, for: .settings)

        XCTAssertEqual(sanitized, .shadow)
    }

    func testStyleSectionsStartWithFormat() {
        XCTAssertEqual(EditorStyleSection.allCases.first, .format)
    }

    func testAnnotateModeClearsStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(.padding, for: .annotate)

        XCTAssertNil(sanitized)
    }
}
