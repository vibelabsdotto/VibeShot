import XCTest
@testable import PrettyShotUI

final class EditorControlStateTests: XCTestCase {
    func testSettingsModeFallsBackToDefaultStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(nil, for: .settings)

        XCTAssertEqual(sanitized, .background)
    }

    func testSettingsModeKeepsSelectedStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(.shadow, for: .settings)

        XCTAssertEqual(sanitized, .shadow)
    }

    func testAnnotateModeClearsStyleSection() {
        let sanitized = EditorControlState.sanitizedStyleSection(.padding, for: .annotate)

        XCTAssertNil(sanitized)
    }
}
