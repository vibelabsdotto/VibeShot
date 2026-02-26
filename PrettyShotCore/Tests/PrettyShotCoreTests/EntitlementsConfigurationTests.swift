import Foundation
import XCTest

final class EntitlementsConfigurationTests: XCTestCase {
    private let expectedAppGroup = "group.com.prettyshot.shared"

    func testShareExtensionEntitlementsIncludeExpectedAppGroup() throws {
        let groups = try loadAppGroups(
            at: "PrettyShotApp/ShareExtension/ShareExtension.entitlements"
        )

        XCTAssertTrue(
            groups.contains(expectedAppGroup),
            "Share extension entitlements must include \(expectedAppGroup)"
        )
    }

    func testAppAndShareExtensionEntitlementsMatchExpectedGroup() throws {
        let appGroups = Set(try loadAppGroups(
            at: "PrettyShotApp/PrettyShotApp.entitlements"
        ))
        let extensionGroups = Set(try loadAppGroups(
            at: "PrettyShotApp/ShareExtension/ShareExtension.entitlements"
        ))

        XCTAssertEqual(
            appGroups,
            extensionGroups,
            "App and share extension must use the same app-group configuration"
        )
        XCTAssertEqual(appGroups, [expectedAppGroup])
    }

    private func loadAppGroups(at relativePath: String) throws -> [String] {
        let rootURL = repositoryRootURL()
        let entitlementsURL = rootURL.appendingPathComponent(relativePath)
        let data = try Data(contentsOf: entitlementsURL)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        let dictionary = try XCTUnwrap(
            plist as? [String: Any],
            "Entitlements plist must be a dictionary at \(relativePath)"
        )

        return try XCTUnwrap(
            dictionary["com.apple.security.application-groups"] as? [String],
            "Missing com.apple.security.application-groups in \(relativePath)"
        )
    }

    private func repositoryRootURL(filePath: String = #filePath) -> URL {
        var url = URL(fileURLWithPath: filePath)
        for _ in 0..<4 {
            url.deleteLastPathComponent()
        }
        return url
    }
}
