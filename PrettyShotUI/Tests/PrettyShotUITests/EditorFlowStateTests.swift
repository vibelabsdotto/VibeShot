import XCTest
@testable import PrettyShotUI

final class EditorFlowStateTests: XCTestCase {
    func testInitialStateStartsInGallery() {
        let state = EditorFlowState()

        XCTAssertEqual(state.route, .gallery)
        XCTAssertFalse(state.isEditorPresented)
        XCTAssertFalse(state.isDiscardConfirmationPresented)
    }

    func testSelectImageTransitionsToEditor() {
        var state = EditorFlowState()

        state.showEditorIfNeeded(hasDocument: true)

        XCTAssertEqual(state.route, .editor)
        XCTAssertTrue(state.isEditorPresented)
    }

    func testBackRequestShowsDiscardConfirmation() {
        var state = EditorFlowState(route: .editor)

        state.requestDiscardConfirmation()

        XCTAssertTrue(state.isDiscardConfirmationPresented)
    }

    func testCancelDiscardKeepsEditorOpen() {
        var state = EditorFlowState(route: .editor, isDiscardConfirmationPresented: true)

        state.cancelDiscardConfirmation()

        XCTAssertEqual(state.route, .editor)
        XCTAssertTrue(state.isEditorPresented)
        XCTAssertFalse(state.isDiscardConfirmationPresented)
    }

    func testConfirmDiscardReturnsToGallery() {
        var state = EditorFlowState(route: .editor, isDiscardConfirmationPresented: true)

        state.confirmDiscard()

        XCTAssertEqual(state.route, .gallery)
        XCTAssertFalse(state.isEditorPresented)
        XCTAssertFalse(state.isDiscardConfirmationPresented)
    }
}
