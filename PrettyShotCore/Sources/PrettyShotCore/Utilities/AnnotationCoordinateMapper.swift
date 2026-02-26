import Foundation
import CoreGraphics

/// Maps annotation rectangles between canvas (gesture) coordinates and original-image coordinates.
public enum AnnotationCoordinateMapper {

    /// Default inner inset used by `ScreenshotCanvas` for fit calculations.
    public static let defaultCanvasInset: CGFloat = 40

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

    /// Returns the rect (in preview-image pixel coordinates) occupied by the original screenshot content.
    public static func originalImageRectInPreview(
        originalImageSize: CGSize,
        styling: StylingOptions
    ) -> CGRect {
        var originX = styling.padding.leading
        var originY = styling.padding.top
        var width = originalImageSize.width
        var height = originalImageSize.height

        if let deviceFrame = styling.deviceFrame,
           let metadata = DeviceFrameService.metadata(for: deviceFrame.type) {
            originX += metadata.screenRect.origin.x
            originY += metadata.screenRect.origin.y
            width = metadata.screenRect.width
            height = metadata.screenRect.height
        }

        return CGRect(x: originX, y: originY, width: width, height: height)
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
