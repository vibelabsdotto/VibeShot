import XCTest
@testable import PrettyShotUI
@testable import PrettyShotCore

final class ExportPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "ExportPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testLoadDefaultExportOptionsFallsBackToPNGForUnknownFormat() {
        defaults.set("gif", forKey: ExportPreferences.defaultExportFormatKey)

        let preferences = ExportPreferences(defaults: defaults)
        let options = preferences.loadDefaultExportOptions()

        XCTAssertEqual(options.format, .png)
    }

    func testLoadDefaultExportOptionsClampsQuality() {
        let preferences = ExportPreferences(defaults: defaults)

        defaults.set(0.01, forKey: ExportPreferences.defaultExportQualityKey)
        XCTAssertEqual(preferences.loadDefaultExportOptions().quality, 0.1, accuracy: 0.0001)

        defaults.set(1.5, forKey: ExportPreferences.defaultExportQualityKey)
        XCTAssertEqual(preferences.loadDefaultExportOptions().quality, 1.0, accuracy: 0.0001)
    }

    func testSaveAndLoadRoundTripUsesSharedKeys() {
        let preferences = ExportPreferences(defaults: defaults)

        preferences.saveDefaultExportOptions(format: .heic, quality: 0.73)
        let options = preferences.loadDefaultExportOptions()

        XCTAssertEqual(options.format, .heic)
        XCTAssertEqual(options.quality, 0.73, accuracy: 0.0001)
        XCTAssertEqual(options.scale, ExportOptions.default.scale, accuracy: 0.0001)
        XCTAssertNil(options.maxDimension)
    }
}
