import XCTest
@testable import PrettyShotCore

final class EditorDefaultsStoreTests: XCTestCase {
    private var suiteName: String!
    private var userDefaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "EditorDefaultsStoreTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testLoadDefaultsUsesFallbackValuesWhenUnset() {
        let store = UserDefaultsEditorDefaultsStore(userDefaults: userDefaults)

        let loaded = store.loadDefaults()

        XCTAssertEqual(loaded.strokeWidth, AnnotationProperties.default.strokeWidth)
        XCTAssertEqual(loaded.padding, .default)
    }

    func testSaveAndLoadStrokeWidthAndPadding() {
        let store = UserDefaultsEditorDefaultsStore(userDefaults: userDefaults)

        store.saveStrokeWidth(11)
        store.savePadding(.large)

        let loaded = store.loadDefaults()

        XCTAssertEqual(loaded.strokeWidth, 11)
        XCTAssertEqual(loaded.padding, .large)
    }
}
