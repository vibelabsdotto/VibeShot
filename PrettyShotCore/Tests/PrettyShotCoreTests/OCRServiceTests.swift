import XCTest
@testable import PrettyShotCore

final class OCRServiceTests: XCTestCase {

    var sut: OCRService!

    override func setUp() async throws {
        sut = OCRService()
    }

    override func tearDown() async throws {
        sut = nil
    }

    func testSupportedLanguages() async throws {
        let languages = try await sut.supportedLanguages()

        XCTAssertFalse(languages.isEmpty, "Should have at least one supported language")
        XCTAssertTrue(languages.contains("en-US"), "Should support English")
    }

    func testFindTextBlocksContainingPoint() async {
        let blocks = [
            RecognizedTextBlock(
                text: "Hello",
                boundingBox: CGRect(x: 0, y: 0, width: 100, height: 30),
                confidence: 0.9
            ),
            RecognizedTextBlock(
                text: "World",
                boundingBox: CGRect(x: 0, y: 50, width: 100, height: 30),
                confidence: 0.9
            )
        ]

        let result = await sut.findTextBlocks(in: blocks, containing: CGPoint(x: 50, y: 15))

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.text, "Hello")
    }

    func testFindTextBlocksIntersectingRect() async {
        let blocks = [
            RecognizedTextBlock(
                text: "Hello",
                boundingBox: CGRect(x: 0, y: 0, width: 100, height: 30),
                confidence: 0.9
            ),
            RecognizedTextBlock(
                text: "World",
                boundingBox: CGRect(x: 0, y: 50, width: 100, height: 30),
                confidence: 0.9
            )
        ]

        let searchRect = CGRect(x: 0, y: 0, width: 50, height: 100)
        let result = await sut.findTextBlocks(in: blocks, intersecting: searchRect)

        XCTAssertEqual(result.count, 2)
    }

    func testSearchText() async {
        let blocks = [
            RecognizedTextBlock(
                text: "Hello World",
                boundingBox: CGRect(x: 0, y: 0, width: 100, height: 30),
                confidence: 0.9
            ),
            RecognizedTextBlock(
                text: "Goodbye Moon",
                boundingBox: CGRect(x: 0, y: 50, width: 100, height: 30),
                confidence: 0.9
            )
        ]

        let result = await sut.searchText("hello", in: blocks, caseSensitive: false)

        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result.first?.text, "Hello World")
    }

    func testSearchTextCaseSensitive() async {
        let blocks = [
            RecognizedTextBlock(
                text: "Hello World",
                boundingBox: CGRect(x: 0, y: 0, width: 100, height: 30),
                confidence: 0.9
            )
        ]

        let result = await sut.searchText("hello", in: blocks, caseSensitive: true)

        XCTAssertTrue(result.isEmpty, "Case-sensitive search should not match")
    }
}
