import Foundation
import Vision
import CoreGraphics

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Service for performing OCR (Optical Character Recognition) on images
public actor OCRService {

    // MARK: - Types

    public enum OCRError: Error, LocalizedError, Sendable {
        case imageConversionFailed
        case recognitionFailed(Error)
        case noTextFound
        case requestCreationFailed

        public var errorDescription: String? {
            switch self {
            case .imageConversionFailed:
                return "Failed to convert image for text recognition"
            case .recognitionFailed(let error):
                return "Text recognition failed: \(error.localizedDescription)"
            case .noTextFound:
                return "No text was found in the image"
            case .requestCreationFailed:
                return "Failed to create text recognition request"
            }
        }
    }

    public enum RecognitionLevel: Sendable {
        case fast
        case accurate

        var visionLevel: VNRequestTextRecognitionLevel {
            switch self {
            case .fast: return .fast
            case .accurate: return .accurate
            }
        }
    }

    // MARK: - Properties

    private let minimumConfidence: Float
    private let recognitionLanguages: [String]

    // MARK: - Initialization

    public init(
        minimumConfidence: Float = 0.5,
        recognitionLanguages: [String] = ["en-US", "de-DE"]
    ) {
        self.minimumConfidence = minimumConfidence
        self.recognitionLanguages = recognitionLanguages
    }

    // MARK: - Public Methods

    /// Recognizes text in an image and returns the recognized text blocks
    /// - Parameters:
    ///   - image: The image to perform OCR on
    ///   - level: Recognition level (fast or accurate)
    /// - Returns: Array of recognized text blocks with their bounding boxes
    public func recognizeText(
        in image: PlatformImage,
        level: RecognitionLevel = .accurate
    ) async throws -> [RecognizedTextBlock] {
        guard let cgImage = image.cgImageRepresentation else {
            throw OCRError.imageConversionFailed
        }

        return try await performRecognition(on: cgImage, level: level, imageSize: image.size)
    }

    /// Recognizes text in a CGImage and returns the recognized text blocks
    /// - Parameters:
    ///   - cgImage: The CGImage to perform OCR on
    ///   - imageSize: The size of the image for coordinate conversion
    ///   - level: Recognition level (fast or accurate)
    /// - Returns: Array of recognized text blocks with their bounding boxes
    public func recognizeText(
        in cgImage: CGImage,
        imageSize: CGSize,
        level: RecognitionLevel = .accurate
    ) async throws -> [RecognizedTextBlock] {
        return try await performRecognition(on: cgImage, level: level, imageSize: imageSize)
    }

    /// Finds text blocks that intersect with a given rect
    /// - Parameters:
    ///   - blocks: Array of recognized text blocks
    ///   - rect: The rect to check intersection with
    /// - Returns: Array of text blocks that intersect with the rect
    public func findTextBlocks(
        in blocks: [RecognizedTextBlock],
        intersecting rect: CGRect
    ) -> [RecognizedTextBlock] {
        blocks.filter { $0.boundingBox.intersects(rect) }
    }

    /// Finds text blocks that contain a specific point
    /// - Parameters:
    ///   - blocks: Array of recognized text blocks
    ///   - point: The point to check
    /// - Returns: Array of text blocks that contain the point
    public func findTextBlocks(
        in blocks: [RecognizedTextBlock],
        containing point: CGPoint
    ) -> [RecognizedTextBlock] {
        blocks.filter { $0.boundingBox.contains(point) }
    }

    /// Searches for specific text within recognized blocks
    /// - Parameters:
    ///   - query: The text to search for
    ///   - blocks: Array of recognized text blocks
    ///   - caseSensitive: Whether the search should be case sensitive
    /// - Returns: Array of text blocks containing the search query
    public func searchText(
        _ query: String,
        in blocks: [RecognizedTextBlock],
        caseSensitive: Bool = false
    ) -> [RecognizedTextBlock] {
        let searchQuery = caseSensitive ? query : query.lowercased()

        return blocks.filter { block in
            let blockText = caseSensitive ? block.text : block.text.lowercased()
            return blockText.contains(searchQuery)
        }
    }

    /// Gets supported recognition languages
    /// - Returns: Array of supported language codes
    public func supportedLanguages() async throws -> [String] {
        let revision = VNRecognizeTextRequest.currentRevision
        return try VNRecognizeTextRequest.supportedRecognitionLanguages(
            for: .accurate,
            revision: revision
        )
    }

    // MARK: - Private Methods

    private func performRecognition(
        on cgImage: CGImage,
        level: RecognitionLevel,
        imageSize: CGSize
    ) async throws -> [RecognizedTextBlock] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { [weak self] request, error in
                guard let self else {
                    continuation.resume(throwing: OCRError.requestCreationFailed)
                    return
                }

                if let error {
                    continuation.resume(throwing: OCRError.recognitionFailed(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                let blocks = self.convertObservations(
                    observations,
                    imageSize: imageSize
                )
                continuation.resume(returning: blocks)
            }

            // Configure the request
            request.recognitionLevel = level.visionLevel
            request.recognitionLanguages = recognitionLanguages
            request.usesLanguageCorrection = true
            request.revision = VNRecognizeTextRequest.currentRevision

            // Perform the request
            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.recognitionFailed(error))
            }
        }
    }

    private nonisolated func convertObservations(
        _ observations: [VNRecognizedTextObservation],
        imageSize: CGSize
    ) -> [RecognizedTextBlock] {
        observations.compactMap { observation -> RecognizedTextBlock? in
            guard let candidate = observation.topCandidates(1).first,
                  candidate.confidence >= minimumConfidence else {
                return nil
            }

            // Convert normalized coordinates to image coordinates
            // Vision uses bottom-left origin, we need top-left origin
            let boundingBox = observation.boundingBox
            let convertedRect = CGRect(
                x: boundingBox.origin.x * imageSize.width,
                y: (1 - boundingBox.origin.y - boundingBox.height) * imageSize.height,
                width: boundingBox.width * imageSize.width,
                height: boundingBox.height * imageSize.height
            )

            return RecognizedTextBlock(
                text: candidate.string,
                boundingBox: convertedRect,
                confidence: candidate.confidence
            )
        }
    }
}

// MARK: - Platform Image Extensions

extension PlatformImage {
    var cgImageRepresentation: CGImage? {
        #if canImport(UIKit)
        return cgImage
        #elseif canImport(AppKit)
        return cgImage(forProposedRect: nil, context: nil, hints: nil)
        #endif
    }
}
