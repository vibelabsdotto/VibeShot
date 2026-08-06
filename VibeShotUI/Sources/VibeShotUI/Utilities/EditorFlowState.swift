import Foundation

enum EditorRoute: Equatable {
    case gallery
    case editor
}

struct EditorFlowState: Equatable {
    var route: EditorRoute = .gallery
    var isDiscardConfirmationPresented = false

    var isEditorPresented: Bool {
        route == .editor
    }

    mutating func showEditorIfNeeded(hasDocument: Bool) {
        guard hasDocument else { return }
        route = .editor
    }

    mutating func showGallery() {
        route = .gallery
        isDiscardConfirmationPresented = false
    }

    mutating func requestDiscardConfirmation() {
        guard route == .editor else { return }
        isDiscardConfirmationPresented = true
    }

    mutating func cancelDiscardConfirmation() {
        isDiscardConfirmationPresented = false
    }

    mutating func confirmDiscard() {
        showGallery()
    }
}
