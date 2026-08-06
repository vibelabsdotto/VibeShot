import Foundation

/// Manages undo/redo history for document changes.
/// Confined to the main actor: it is only used from `EditorViewModel`.
@MainActor
@Observable
public final class HistoryManager<State: Sendable & Equatable> {

    // MARK: - Types

    public struct HistoryEntry: Sendable {
        let state: State
        let timestamp: Date
        let description: String?

        init(state: State, description: String? = nil) {
            self.state = state
            self.timestamp = Date()
            self.description = description
        }
    }

    // MARK: - Properties

    private var undoStack: [HistoryEntry] = []
    private var redoStack: [HistoryEntry] = []
    private let maxHistorySize: Int

    public private(set) var currentState: State

    public var canUndo: Bool {
        !undoStack.isEmpty
    }

    public var canRedo: Bool {
        !redoStack.isEmpty
    }

    public var undoDescription: String? {
        undoStack.last?.description
    }

    public var redoDescription: String? {
        redoStack.last?.description
    }

    public var historyCount: Int {
        undoStack.count
    }

    // MARK: - Initialization

    public init(initialState: State, maxHistorySize: Int = 50) {
        self.currentState = initialState
        self.maxHistorySize = maxHistorySize
    }

    // MARK: - Public Methods

    /// Records a new state change
    /// - Parameters:
    ///   - state: The new state
    ///   - description: Optional description of the change
    public func record(_ state: State, description: String? = nil) {
        guard state != currentState else { return }

        // Push current state to undo stack
        undoStack.append(HistoryEntry(state: currentState, description: description))

        // Limit history size
        if undoStack.count > maxHistorySize {
            undoStack.removeFirst()
        }

        // Clear redo stack on new action
        redoStack.removeAll()

        // Update current state
        currentState = state
    }

    /// Undoes the last change
    /// - Returns: The previous state, or nil if nothing to undo
    @discardableResult
    public func undo() -> State? {
        guard let entry = undoStack.popLast() else {
            return nil
        }

        // Push current state to redo stack
        redoStack.append(HistoryEntry(state: currentState, description: entry.description))

        currentState = entry.state
        return currentState
    }

    /// Redoes the last undone change
    /// - Returns: The restored state, or nil if nothing to redo
    @discardableResult
    public func redo() -> State? {
        guard let entry = redoStack.popLast() else {
            return nil
        }

        // Push current state to undo stack
        undoStack.append(HistoryEntry(state: currentState, description: entry.description))

        currentState = entry.state
        return currentState
    }

    /// Clears all history
    public func clearHistory() {
        undoStack.removeAll()
        redoStack.removeAll()
    }

    /// Resets to a new initial state, clearing all history
    public func reset(to state: State) {
        clearHistory()
        currentState = state
    }
}

// MARK: - Document State for History

/// Represents a snapshot of the document state for history tracking
public struct DocumentSnapshot: Sendable, Equatable {
    public let annotations: [Annotation]
    public let styling: StylingOptions

    public init(annotations: [Annotation], styling: StylingOptions) {
        self.annotations = annotations
        self.styling = styling
    }

    @MainActor
    public init(from document: ScreenshotDocument) {
        self.annotations = document.annotations
        self.styling = document.styling
    }
}
