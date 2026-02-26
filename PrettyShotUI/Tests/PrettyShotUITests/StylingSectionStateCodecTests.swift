import XCTest
@testable import PrettyShotUI

final class StylingSectionStateCodecTests: XCTestCase {
    func testRoundTripEncodeDecodeForMultipleSections() {
        let original: Set<StylingSection> = [.background, .padding, .deviceFrame]

        let encoded = StylingSectionStateCodec.encode(original)
        let decoded = StylingSectionStateCodec.decode(encoded)

        XCTAssertEqual(decoded, original)
    }

    func testDecodeIgnoresUnknownTokens() {
        let decoded = StylingSectionStateCodec.decode("background,unknown,padding,not-a-section")

        XCTAssertEqual(decoded, Set([.background, .padding]))
    }

    func testDecodeFallsBackToBackgroundForEmptyOrUnknownState() {
        XCTAssertEqual(StylingSectionStateCodec.decode(""), Set([.background]))
        XCTAssertEqual(StylingSectionStateCodec.decode("unknown"), Set([.background]))
    }
}
