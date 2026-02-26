import XCTest
@testable import PrettyShotUI

final class StylingSectionStateCodecTests: XCTestCase {
    func testRoundTripEncodeDecodeForMultipleSections() {
        let original: Set<StylingSection> = [.format, .background, .padding, .deviceFrame]

        let encoded = StylingSectionStateCodec.encode(original)
        let decoded = StylingSectionStateCodec.decode(encoded)

        XCTAssertEqual(decoded, original)
    }

    func testDecodeIgnoresUnknownTokens() {
        let decoded = StylingSectionStateCodec.decode("background,unknown,padding,not-a-section")

        XCTAssertEqual(decoded, Set([.background, .padding]))
    }

    func testDecodeFallsBackToFormatForEmptyOrUnknownState() {
        XCTAssertEqual(StylingSectionStateCodec.decode(""), Set([.format]))
        XCTAssertEqual(StylingSectionStateCodec.decode("unknown"), Set([.format]))
    }
}
