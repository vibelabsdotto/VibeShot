import Foundation
import Combine

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Main view model for the screenshot editor
@MainActor
@Observable
public final class EditorViewModel {

    // MARK: - Published State

    public private(set) var document: ScreenshotDocument?
    public private(set) var previewImage: PlatformImage?
    public private(set) var isProcessing: Bool = false
    public private(set) var errorMessage: String?

    public var selectedTool: AnnotationType?
    public var selectedColor: AnnotationColor = .red
    public var annotationProperties: AnnotationProperties = .default

    // MARK: - History

    public private(set) var historyManager: HistoryManager<DocumentSnapshot>?

    public var canUndo: Bool {
        historyManager?.canUndo ?? false
    }

    public var canRedo: Bool {
        historyManager?.canRedo ?? false
    }

    // MARK: - Services

    private let imageProcessor: ImageProcessor
    private let ocrService: OCRService
    private let exportService: ExportService
    private let deviceFrameService: DeviceFrameService
    private let defaultsStore: EditorDefaultsStoring

    // MARK: - Private State

    private var previewTask: Task<Void, Never>?

    // MARK: - Initialization

    public init(
        imageProcessor: ImageProcessor = ImageProcessor(),
        ocrService: OCRService = OCRService(),
        exportService: ExportService = ExportService(),
        deviceFrameService: DeviceFrameService = DeviceFrameService(),
        defaultsStore: EditorDefaultsStoring = UserDefaultsEditorDefaultsStore()
    ) {
        self.imageProcessor = imageProcessor
        self.ocrService = ocrService
        self.exportService = exportService
        self.deviceFrameService = deviceFrameService
        self.defaultsStore = defaultsStore

        let defaults = defaultsStore.loadDefaults()
        var loadedProperties = AnnotationProperties.default
        loadedProperties.strokeWidth = clampedStrokeWidth(defaults.strokeWidth)
        self.annotationProperties = loadedProperties
    }

    // MARK: - Document Management

    /// Loads a new screenshot into the editor
    public func loadScreenshot(_ image: PlatformImage) async {
        isProcessing = true
        errorMessage = nil

        // Create new document
        let newDocument = ScreenshotDocument(originalImage: image)
        let defaults = defaultsStore.loadDefaults()
        newDocument.styling.padding = defaults.padding
        newDocument.styling.showWatermark = defaults.showWatermark

        // Perform OCR in background
        do {
            let textBlocks = try await ocrService.recognizeText(in: image)
            newDocument.recognizedTextBlocks = textBlocks
        } catch {
            // OCR failure is non-fatal, continue without text recognition
            print("OCR failed: \(error.localizedDescription)")
        }

        document = newDocument

        // Initialize history
        historyManager = HistoryManager(
            initialState: DocumentSnapshot(from: newDocument)
        )

        // Generate initial preview
        await updatePreview()

        isProcessing = false
    }

    /// Clears the current document
    public func clearDocument() {
        document = nil
        previewImage = nil
        historyManager = nil
        selectedTool = nil
    }

    // MARK: - Annotations

    /// Adds an annotation to the document
    public func addAnnotation(_ annotation: Annotation) {
        guard let document else { return }

        document.addAnnotation(annotation)
        recordState(description: "Add \(annotation.type.displayName)")
        schedulePreviewUpdate()
    }

    /// Removes an annotation from the document
    public func removeAnnotation(withId id: UUID) {
        guard let document else { return }

        document.removeAnnotation(withId: id)
        recordState(description: "Remove annotation")
        schedulePreviewUpdate()
    }

    /// Updates an existing annotation
    public func updateAnnotation(_ annotation: Annotation) {
        guard let document else { return }

        document.updateAnnotation(annotation)
        recordState(description: "Update annotation")
        schedulePreviewUpdate()
    }

    /// Creates an annotation for the selected tool at the given frame
    public func createAnnotation(at frame: CGRect) -> Annotation? {
        guard let tool = selectedTool else { return nil }

        let annotation = Annotation(
            type: tool,
            frame: frame,
            color: tool == .highlight ? .highlightYellow : selectedColor,
            properties: annotationProperties
        )

        return annotation
    }

    // MARK: - Styling

    /// Updates the document styling
    public func updateStyling(_ styling: StylingOptions) {
        guard let document else { return }

        document.styling = styling
        recordState(description: "Update styling")
        schedulePreviewUpdate()
    }

    /// Updates a specific styling property
    public func updateBackground(_ background: CanvasBackground) {
        guard let document else { return }

        document.styling.background = background
        recordState(description: "Change background")
        schedulePreviewUpdate()
    }

    public func updateCornerRadius(_ radius: CGFloat) {
        guard let document else { return }

        document.styling.cornerRadius = radius
        recordState(description: "Change corner radius")
        schedulePreviewUpdate()
    }

    public func updateShadow(_ shadow: CanvasShadow) {
        guard let document else { return }

        document.styling.shadow = shadow
        recordState(description: "Change shadow")
        schedulePreviewUpdate()
    }

    public func updateDeviceFrame(_ frame: DeviceFrame?) {
        guard let document else { return }

        document.styling.deviceFrame = frame
        recordState(description: frame == nil ? "Remove frame" : "Add device frame")
        schedulePreviewUpdate()
    }

    /// Applies a style preset (sets device frame + background at once)
    public func applyStylePreset(_ preset: StylePreset) {
        guard let document else { return }

        document.styling.deviceFrame = preset.deviceFrame
        document.styling.background = preset.background
        if let aspectRatio = preset.aspectRatio {
            document.styling.aspectRatio = aspectRatio
        }
        recordState(description: "Apply \(preset.name)")
        schedulePreviewUpdate()
    }

    public func updatePadding(_ padding: EdgePadding) {
        defaultsStore.savePadding(padding)
        guard let document else { return }

        document.styling.padding = padding
        recordState(description: "Change padding")
        schedulePreviewUpdate()
    }

    public func updateNoiseIntensity(_ intensity: CGFloat) {
        guard let document else { return }

        document.styling.noiseIntensity = intensity
        recordState(description: "Change noise")
        schedulePreviewUpdate()
    }

    public func updateShowWatermark(_ show: Bool) {
        defaultsStore.saveShowWatermark(show)
        guard let document else { return }

        document.styling.showWatermark = show
        recordState(description: show ? "Show watermark" : "Hide watermark")
        schedulePreviewUpdate()
    }

    public func updateAspectRatio(_ aspectRatio: AspectRatio?) {
        guard let document else { return }

        document.styling.aspectRatio = aspectRatio
        let description = aspectRatio?.displayName ?? "Original"
        recordState(description: "Change format to \(description)")
        schedulePreviewUpdate()
    }

    public func updateStrokeWidth(_ strokeWidth: CGFloat) {
        let clampedWidth = clampedStrokeWidth(strokeWidth)
        annotationProperties.strokeWidth = clampedWidth
        defaultsStore.saveStrokeWidth(clampedWidth)
    }

    // MARK: - History (Undo/Redo)

    /// Undoes the last action
    public func undo() {
        guard let historyManager, let state = historyManager.undo() else { return }

        applySnapshot(state)
        schedulePreviewUpdate()
    }

    /// Redoes the last undone action
    public func redo() {
        guard let historyManager, let state = historyManager.redo() else { return }

        applySnapshot(state)
        schedulePreviewUpdate()
    }

    // MARK: - Export

    /// Exports the document with the given options
    public func export(options: ExportOptions = .default) async throws -> ExportResult {
        guard let document else {
            throw ExportError.noDocument
        }

        isProcessing = true
        defer { isProcessing = false }

        let result = try await exportService.exportDocument(
            document,
            using: imageProcessor,
            options: options
        )

        return result
    }

    /// Copies the result to clipboard
    public func copyToClipboard() async throws {
        guard let document else {
            throw ExportError.noDocument
        }

        isProcessing = true
        defer { isProcessing = false }

        let processedImage = try await imageProcessor.processDocument(document)
        try await exportService.copyToClipboard(image: processedImage)
    }

    /// Creates a temporary file for sharing
    public func createShareFile(options: ExportOptions = .default) async throws -> URL {
        guard let document else {
            throw ExportError.noDocument
        }

        isProcessing = true
        defer { isProcessing = false }

        let processedImage = try await imageProcessor.processDocument(document)
        return try await exportService.createTemporaryFile(for: processedImage, options: options)
    }

    // MARK: - Text Detection Helpers

    /// Finds text blocks at a given point
    public func findTextBlocks(at point: CGPoint) async -> [RecognizedTextBlock] {
        guard let document else { return [] }
        return await ocrService.findTextBlocks(in: document.recognizedTextBlocks, containing: point)
    }

    /// Finds text blocks intersecting a rect
    public func findTextBlocks(intersecting rect: CGRect) async -> [RecognizedTextBlock] {
        guard let document else { return [] }
        return await ocrService.findTextBlocks(in: document.recognizedTextBlocks, intersecting: rect)
    }

    // MARK: - Private Methods

    private func recordState(description: String) {
        guard let document, let historyManager else { return }
        historyManager.record(DocumentSnapshot(from: document), description: description)
    }

    private func applySnapshot(_ snapshot: DocumentSnapshot) {
        guard let document else { return }

        // Clear and re-add annotations
        for annotation in document.annotations {
            document.removeAnnotation(withId: annotation.id)
        }
        for annotation in snapshot.annotations {
            document.addAnnotation(annotation)
        }

        document.styling = snapshot.styling
    }

    private func schedulePreviewUpdate() {
        previewTask?.cancel()
        previewTask = Task {
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms debounce
            guard !Task.isCancelled else { return }
            await updatePreview()
        }
    }

    private func updatePreview() async {
        guard let document else {
            previewImage = nil
            return
        }

        do {
            previewImage = try await imageProcessor.processDocument(document)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func clampedStrokeWidth(_ strokeWidth: CGFloat) -> CGFloat {
        min(
            max(strokeWidth, AnnotationProperties.strokeWidthRange.lowerBound),
            AnnotationProperties.strokeWidthRange.upperBound
        )
    }

    // MARK: - Errors

    public enum ExportError: Error, LocalizedError {
        case noDocument

        public var errorDescription: String? {
            switch self {
            case .noDocument:
                return "No document to export"
            }
        }
    }
}
