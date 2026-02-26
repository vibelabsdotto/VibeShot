import XCTest
@testable import PrettyShotCore

final class IncomingImageSourceParserTests: XCTestCase {

    func testParsesAppGroupFileURL() {
        let url = URL(string: "prettyshot://open?file=shared_screenshot_123.png")!
        let source = IncomingImageSourceParser.parse(url)

        XCTAssertEqual(source, .appGroupFile(name: "shared_screenshot_123.png"))
    }

    func testParsesLocalFileURL() {
        let url = URL(fileURLWithPath: "/tmp/example.png")
        let source = IncomingImageSourceParser.parse(url)

        XCTAssertEqual(source, .localFile(url: url))
    }

    func testRejectsUnsupportedDeepLink() {
        let url = URL(string: "prettyshot://open")!
        let source = IncomingImageSourceParser.parse(url)

        XCTAssertEqual(source, .unsupported)
    }

    func testParsesPercentEncodedFileName() {
        let url = URL(string: "prettyshot://open?file=shared%20screenshot%20final.png")!
        let source = IncomingImageSourceParser.parse(url)

        XCTAssertEqual(source, .appGroupFile(name: "shared screenshot final.png"))
    }
}
