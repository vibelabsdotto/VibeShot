import Foundation
import CoreGraphics

/// Maps annotation rectangles between canvas (gesture) coordinates and original-image coordinates.
public enum AnnotationCoordinateMapper {

    /// Default inner inset used by `ScreenshotCanvas` for fit calculations.
    public static let defaultCanvasInset: CGFloat = 40
    private static let ratioTolerance: CGFloat = 0.0001

    public struct CanvasLayout: Sendable, Hashable {
        public let canvasSize: CGSize
        public let contentRect: CGRect

        public init(canvasSize: CGSize, contentRect: CGRect) {
            self.canvasSize = canvasSize
            self.contentRect = contentRect
        }
    }

    /// Computes the fit scale used to display an image inside the canvas.
    public static func fitScale(
        previewImageSize: CGSize,
        containerSize: CGSize,
        canvasInset: CGFloat = defaultCanvasInset
    ) -> CGFloat {
        guard previewImageSize.width > 0, previewImageSize.height > 0 else {
            return 1
        }

        let availableWidth = max(containerSize.width - canvasInset, 1)
        let availableHeight = max(containerSize.height - canvasInset, 1)
        return min(availableWidth / previewImageSize.width, availableHeight / previewImageSize.height)
    }

    /// Calculates the displayed preview-image rect in canvas coordinates.
    public static func previewRect(
        previewImageSize: CGSize,
        containerSize: CGSize,
        totalScale: CGFloat,
        panOffset: CGSize
    ) -> CGRect {
        let displayWidth = previewImageSize.width * totalScale
        let displayHeight = previewImageSize.height * totalScale
        let originX = (containerSize.width - displayWidth) / 2 + panOffset.width
        let originY = (containerSize.height - displayHeight) / 2 + panOffset.height
        return CGRect(x: originX, y: originY, width: displayWidth, height: displayHeight)
    }

    /// Computes the final canvas size and content position for a rendered document.
    /// All coordinates are in top-left origin, matching SwiftUI/image pixel coordinates.
    public static func canvasLayout(
        contentSize: CGSize,
        styling: StylingOptions
    ) -> CanvasLayout {
        let baseCanvasSize = CGSize(
            width: max(contentSize.width + styling.padding.leading + styling.padding.trailing, 1),
            height: max(contentSize.height + styling.padding.top + styling.padding.bottom, 1)
        )
        let canvasSize = resolvedCanvasSize(baseCanvasSize: baseCanvasSize, aspectRatio: styling.aspectRatio)
        let horizontalInset = max((canvasSize.width - baseCanvasSize.width) / 2, 0)
        let verticalInset = max((canvasSize.height - baseCanvasSize.height) / 2, 0)

        let contentRect = CGRect(
            x: horizontalInset + styling.padding.leading,
            y: verticalInset + styling.padding.top,
            width: contentSize.width,
            height: contentSize.height
        )

        return CanvasLayout(canvasSize: canvasSize, contentRect: contentRect)
    }

    /// Resolves a target canvas size for a given base size and optional aspect ratio.
    public static func resolvedCanvasSize(
        baseCanvasSize: CGSize,
        aspectRatio: AspectRatio?
    ) -> CGSize {
        let baseWidth = max(baseCanvasSize.width, 1)
        let baseHeight = max(baseCanvasSize.height, 1)
        guard let targetRatio = aspectRatio?.ratio, targetRatio > 0 else {
            return CGSize(width: ceil(baseWidth), height: ceil(baseHeight))
        }

        let currentRatio = baseWidth / baseHeight
        if abs(currentRatio - targetRatio) <= ratioTolerance {
            return CGSize(width: ceil(baseWidth), height: ceil(baseHeight))
        }

        if currentRatio > targetRatio {
            // Too wide: expand height.
            let expandedHeight = max(baseWidth / targetRatio, baseHeight)
            return CGSize(width: ceil(baseWidth), height: ceil(expandedHeight))
        }

        // Too tall: expand width.
        let expandedWidth = max(baseHeight * targetRatio, baseWidth)
        return CGSize(width: ceil(expandedWidth), height: ceil(baseHeight))
    }

    /// Returns the rect (in preview-image pixel coordinates) occupied by the original screenshot content.
    public static func originalImageRectInPreview(
        originalImageSize: CGSize,
        styling: StylingOptions
    ) -> CGRect {
        let contentSize: CGSize
        let originalRectWithinContent: CGRect

        if let deviceFrame = styling.deviceFrame,
           let metadata = DeviceFrameService.metadata(for: deviceFrame.type) {
            contentSize = metadata.frameSize
            originalRectWithinContent = metadata.screenRect
        } else {
            contentSize = originalImageSize
            originalRectWithinContent = CGRect(origin: .zero, size: originalImageSize)
        }

        let layout = canvasLayout(contentSize: contentSize, styling: styling)
        return originalRectWithinContent.offsetBy(
            dx: layout.contentRect.minX,
            dy: layout.contentRect.minY
        )
    }

    /// Converts a rect from canvas coordinates into original-image coordinates.
    public static func canvasRectToOriginalImageRect(
        canvasRect: CGRect,
        previewRect: CGRect,
        previewImageSize: CGSize,
        originalImageRectInPreview: CGRect,
        originalImageSize: CGSize
    ) -> CGRect {
        guard previewRect.width > 0,
              previewRect.height > 0,
              previewImageSize.width > 0,
              previewImageSize.height > 0,
              originalImageRectInPreview.width > 0,
              originalImageRectInPreview.height > 0,
              originalImageSize.width > 0,
              originalImageSize.height > 0 else {
            return .zero
        }

        let standardizedCanvasRect = canvasRect.standardized
        let canvasToPreviewScaleX = previewImageSize.width / previewRect.width
        let canvasToPreviewScaleY = previewImageSize.height / previewRect.height

        let previewRectFromCanvas = CGRect(
            x: (standardizedCanvasRect.minX - previewRect.minX) * canvasToPreviewScaleX,
            y: (standardizedCanvasRect.minY - previewRect.minY) * canvasToPreviewScaleY,
            width: standardizedCanvasRect.width * canvasToPreviewScaleX,
            height: standardizedCanvasRect.height * canvasToPreviewScaleY
        )

        let normalizedX = (previewRectFromCanvas.minX - originalImageRectInPreview.minX) / originalImageRectInPreview.width
        let normalizedY = (previewRectFromCanvas.minY - originalImageRectInPreview.minY) / originalImageRectInPreview.height
        let normalizedWidth = previewRectFromCanvas.width / originalImageRectInPreview.width
        let normalizedHeight = previewRectFromCanvas.height / originalImageRectInPreview.height

        let imageRect = CGRect(
            x: normalizedX * originalImageSize.width,
            y: normalizedY * originalImageSize.height,
            width: normalizedWidth * originalImageSize.width,
            height: normalizedHeight * originalImageSize.height
        )

        return clampToImageBounds(imageRect, imageSize: originalImageSize)
    }

    /// Converts a rect from original-image coordinates back to canvas coordinates.
    public static func originalImageRectToCanvasRect(
        originalImageRect: CGRect,
        previewRect: CGRect,
        previewImageSize: CGSize,
        originalImageRectInPreview: CGRect,
        originalImageSize: CGSize
    ) -> CGRect {
        guard previewRect.width > 0,
              previewRect.height > 0,
              previewImageSize.width > 0,
              previewImageSize.height > 0,
              originalImageRectInPreview.width > 0,
              originalImageRectInPreview.height > 0,
              originalImageSize.width > 0,
              originalImageSize.height > 0 else {
            return .zero
        }

        let normalizedRect = CGRect(
            x: originalImageRect.minX / originalImageSize.width,
            y: originalImageRect.minY / originalImageSize.height,
            width: originalImageRect.width / originalImageSize.width,
            height: originalImageRect.height / originalImageSize.height
        )

        let previewPixelRect = CGRect(
            x: originalImageRectInPreview.minX + normalizedRect.minX * originalImageRectInPreview.width,
            y: originalImageRectInPreview.minY + normalizedRect.minY * originalImageRectInPreview.height,
            width: normalizedRect.width * originalImageRectInPreview.width,
            height: normalizedRect.height * originalImageRectInPreview.height
        )

        let previewToCanvasScaleX = previewRect.width / previewImageSize.width
        let previewToCanvasScaleY = previewRect.height / previewImageSize.height

        return CGRect(
            x: previewRect.minX + previewPixelRect.minX * previewToCanvasScaleX,
            y: previewRect.minY + previewPixelRect.minY * previewToCanvasScaleY,
            width: previewPixelRect.width * previewToCanvasScaleX,
            height: previewPixelRect.height * previewToCanvasScaleY
        )
    }

    /// Converts a point from canvas coordinates into original-image coordinates.
    public static func canvasPointToOriginalImagePoint(
        canvasPoint: CGPoint,
        previewRect: CGRect,
        previewImageSize: CGSize,
        originalImageRectInPreview: CGRect,
        originalImageSize: CGSize
    ) -> CGPoint {
        guard previewRect.width > 0,
              previewRect.height > 0,
              previewImageSize.width > 0,
              previewImageSize.height > 0,
              originalImageRectInPreview.width > 0,
              originalImageRectInPreview.height > 0,
              originalImageSize.width > 0,
              originalImageSize.height > 0 else {
            return .zero
        }

        let canvasToPreviewScaleX = previewImageSize.width / previewRect.width
        let canvasToPreviewScaleY = previewImageSize.height / previewRect.height
        let previewPoint = CGPoint(
            x: (canvasPoint.x - previewRect.minX) * canvasToPreviewScaleX,
            y: (canvasPoint.y - previewRect.minY) * canvasToPreviewScaleY
        )

        let normalizedX = (previewPoint.x - originalImageRectInPreview.minX) / originalImageRectInPreview.width
        let normalizedY = (previewPoint.y - originalImageRectInPreview.minY) / originalImageRectInPreview.height
        let imagePoint = CGPoint(
            x: normalizedX * originalImageSize.width,
            y: normalizedY * originalImageSize.height
        )

        return clampPointToImageBounds(imagePoint, imageSize: originalImageSize)
    }

    /// Converts a point from original-image coordinates back to canvas coordinates.
    public static func originalImagePointToCanvasPoint(
        originalImagePoint: CGPoint,
        previewRect: CGRect,
        previewImageSize: CGSize,
        originalImageRectInPreview: CGRect,
        originalImageSize: CGSize
    ) -> CGPoint {
        guard previewRect.width > 0,
              previewRect.height > 0,
              previewImageSize.width > 0,
              previewImageSize.height > 0,
              originalImageRectInPreview.width > 0,
              originalImageRectInPreview.height > 0,
              originalImageSize.width > 0,
              originalImageSize.height > 0 else {
            return .zero
        }

        let clampedPoint = clampPointToImageBounds(originalImagePoint, imageSize: originalImageSize)
        let normalizedX = clampedPoint.x / originalImageSize.width
        let normalizedY = clampedPoint.y / originalImageSize.height
        let previewPoint = CGPoint(
            x: originalImageRectInPreview.minX + normalizedX * originalImageRectInPreview.width,
            y: originalImageRectInPreview.minY + normalizedY * originalImageRectInPreview.height
        )

        let previewToCanvasScaleX = previewRect.width / previewImageSize.width
        let previewToCanvasScaleY = previewRect.height / previewImageSize.height
        return CGPoint(
            x: previewRect.minX + previewPoint.x * previewToCanvasScaleX,
            y: previewRect.minY + previewPoint.y * previewToCanvasScaleY
        )
    }

    private static func clampToImageBounds(_ rect: CGRect, imageSize: CGSize) -> CGRect {
        let originalWidth = imageSize.width
        let originalHeight = imageSize.height
        guard originalWidth > 0, originalHeight > 0 else {
            return .zero
        }

        let minDimension: CGFloat = 1
        let maxX = max(originalWidth - minDimension, 0)
        let maxY = max(originalHeight - minDimension, 0)

        let standardized = rect.standardized
        let clampedX = max(0, min(standardized.minX, maxX))
        let clampedY = max(0, min(standardized.minY, maxY))
        let clampedWidth = min(max(standardized.width, minDimension), originalWidth - clampedX)
        let clampedHeight = min(max(standardized.height, minDimension), originalHeight - clampedY)

        return CGRect(x: clampedX, y: clampedY, width: clampedWidth, height: clampedHeight)
    }

    private static func clampPointToImageBounds(_ point: CGPoint, imageSize: CGSize) -> CGPoint {
        let originalWidth = imageSize.width
        let originalHeight = imageSize.height
        guard originalWidth > 0, originalHeight > 0 else {
            return .zero
        }

        return CGPoint(
            x: max(0, min(point.x, originalWidth)),
            y: max(0, min(point.y, originalHeight))
        )
    }
}
