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
/// Note: This class is designed to be used from the main thread in UI contexts
@Observable
public final class ScreenshotDocument: Identifiable, @unchecked Sendable {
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
