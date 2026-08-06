import Foundation
import CoreGraphics

#if canImport(UIKit)
import UIKit
public typealias PlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
public typealias PlatformImage = NSImage
#endif

/// Represents a screenshot document with all its modifications
/// Note: This class is confined to the main actor (UI contexts). To hand
/// document state to the render pipeline, create a `DocumentRenderInput`.
@MainActor
@Observable
public final class ScreenshotDocument: Identifiable {
    public let id: UUID
    public let originalImage: PlatformImage
    public private(set) var annotations: [Annotation]
    public var styling: StylingOptions
    public var recognizedTextBlocks: [RecognizedTextBlock]

    public init(
        id: UUID = UUID(),
        originalImage: PlatformImage,
        annotations: [Annotation] = [],
        styling: StylingOptions = .default,
        recognizedTextBlocks: [RecognizedTextBlock] = []
    ) {
        self.id = id
        self.originalImage = originalImage
        self.annotations = annotations
        self.styling = styling
        self.recognizedTextBlocks = recognizedTextBlocks
    }

    public func addAnnotation(_ annotation: Annotation) {
        annotations.append(annotation)
    }

    public func removeAnnotation(withId id: UUID) {
        annotations.removeAll { $0.id == id }
    }

    public func updateAnnotation(_ annotation: Annotation) {
        if let index = annotations.firstIndex(where: { $0.id == annotation.id }) {
            annotations[index] = annotation
        }
    }
}

/// Represents a block of text recognized by OCR
public struct RecognizedTextBlock: Identifiable, Sendable, Hashable {
    public let id: UUID
    public let text: String
    public let boundingBox: CGRect
    public let confidence: Float

    public init(
        id: UUID = UUID(),
        text: String,
        boundingBox: CGRect,
        confidence: Float
    ) {
        self.id = id
        self.text = text
        self.boundingBox = boundingBox
        self.confidence = confidence
    }
}

/// Immutable, value-semantic snapshot of everything the render pipeline needs.
///
/// `ScreenshotDocument` is main-actor-confined and mutable; this snapshot is
/// created on the main actor and then safely handed to the `ImageProcessor`
/// actor, so rendering never races with UI edits.
public struct DocumentRenderInput: Sendable {
    public let originalImage: PlatformImage
    public let annotations: [Annotation]
    public let styling: StylingOptions
    public let recognizedTextBlocks: [RecognizedTextBlock]

    public init(
        originalImage: PlatformImage,
        annotations: [Annotation],
        styling: StylingOptions,
        recognizedTextBlocks: [RecognizedTextBlock] = []
    ) {
        self.originalImage = originalImage
        self.annotations = annotations
        self.styling = styling
        self.recognizedTextBlocks = recognizedTextBlocks
    }

    @MainActor
    public init(from document: ScreenshotDocument) {
        self.originalImage = document.originalImage
        self.annotations = document.annotations
        self.styling = document.styling
        self.recognizedTextBlocks = document.recognizedTextBlocks
    }
}
