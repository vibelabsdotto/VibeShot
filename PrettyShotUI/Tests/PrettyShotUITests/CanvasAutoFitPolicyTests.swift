import XCTest
import PrettyShotCore
@testable import PrettyShotUI

final class CanvasAutoFitPolicyTests: XCTestCase {
    func testTriggerKeyChangesWhenDocumentIDChanges() {
        let first = CanvasAutoFitPolicy.triggerKey(
            documentID: UUID(uuidString: "11111111-1111-1111-1111-111111111111"),
            aspectRatio: .landscape16x9,
            frameType: .iPhone15Pro
        )
        let second = CanvasAutoFitPolicy.triggerKey(
            documentID: UUID(uuidString: "22222222-2222-2222-2222-222222222222"),
            aspectRatio: .landscape16x9,
            frameType: .iPhone15Pro
        )

        XCTAssertNotEqual(first, second)
    }

    func testTriggerKeyChangesWhenAspectRatioChanges() {
        let documentID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")
        let first = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .original,
            frameType: .iPhone15Pro
        )
        let second = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .landscape16x9,
            frameType: .iPhone15Pro
        )

        XCTAssertNotEqual(first, second)
    }

    func testTriggerKeyChangesWhenFrameTypeChanges() {
        let documentID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")
        let first = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .landscape16x9,
            frameType: .iPhone15
        )
        let second = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .landscape16x9,
            frameType: .iPhone14Pro
        )

        XCTAssertNotEqual(first, second)
    }

    func testTriggerKeyRemainsSameForNonRelevantChanges() {
        let documentID = UUID(uuidString: "11111111-1111-1111-1111-111111111111")
        let first = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .landscape4x3,
            frameType: .iPhone15
        )
        let second = CanvasAutoFitPolicy.triggerKey(
            documentID: documentID,
            aspectRatio: .landscape4x3,
            frameType: .iPhone15
        )

        XCTAssertEqual(first, second)
    }
}
