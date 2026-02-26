import XCTest
@testable import PrettyShotCore

final class AnnotationCoordinateMapperTests: XCTestCase {

    func testRoundTripWithoutPaddingPanOrZoom() {
        let originalImageSize = CGSize(width: 1000, height: 500)
        let previewImageSize = originalImageSize
        let containerSize = CGSize(width: 1200, height: 800)
        let fitScale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: previewImageSize,
            containerSize: containerSize
        )
        let previewRect = AnnotationCoordinateMapper.previewRect(
            previewImageSize: previewImageSize,
            containerSize: containerSize,
            totalScale: fitScale,
            panOffset: .zero
        )

        var styling = StylingOptions.default
        styling.padding = .none
        styling.deviceFrame = nil
        let originalInPreview = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )

        let originalRect = CGRect(x: 120, y: 40, width: 320, height: 100)
        let canvasRect = AnnotationCoordinateMapper.originalImageRectToCanvasRect(
            originalImageRect: originalRect,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )
        let mappedBack = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
            canvasRect: canvasRect,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )

        assertRectsEqual(mappedBack, originalRect, accuracy: 0.001)
    }

    func testRoundTripWithZoomPanAndPadding() {
        let originalImageSize = CGSize(width: 1200, height: 900)
        let padding = EdgePadding(top: 30, leading: 50, bottom: 70, trailing: 10)
        let previewImageSize = CGSize(
            width: originalImageSize.width + padding.leading + padding.trailing,
            height: originalImageSize.height + padding.top + padding.bottom
        )
        let containerSize = CGSize(width: 1600, height: 1200)
        let fitScale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: previewImageSize,
            containerSize: containerSize
        )
        let totalScale = fitScale * 1.8
        let previewRect = AnnotationCoordinateMapper.previewRect(
            previewImageSize: previewImageSize,
            containerSize: containerSize,
            totalScale: totalScale,
            panOffset: CGSize(width: 140, height: -85)
        )

        var styling = StylingOptions.default
        styling.padding = padding
        styling.deviceFrame = nil
        let originalInPreview = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )

        let originalRect = CGRect(x: 260, y: 180, width: 420, height: 260)
        let canvasRect = AnnotationCoordinateMapper.originalImageRectToCanvasRect(
            originalImageRect: originalRect,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )
        let mappedBack = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
            canvasRect: canvasRect,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )

        assertRectsEqual(mappedBack, originalRect, accuracy: 0.001)
    }

    func testMappingClampsToImageBounds() {
        let originalImageSize = CGSize(width: 400, height: 300)
        let previewImageSize = originalImageSize
        let previewRect = CGRect(x: 100, y: 100, width: 400, height: 300)
        let originalInPreview = CGRect(origin: .zero, size: originalImageSize)

        let farOutsideCanvasRect = CGRect(x: -800, y: -500, width: 2400, height: 1600)
        let mapped = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
            canvasRect: farOutsideCanvasRect,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )

        XCTAssertGreaterThanOrEqual(mapped.minX, 0)
        XCTAssertGreaterThanOrEqual(mapped.minY, 0)
        XCTAssertLessThanOrEqual(mapped.maxX, originalImageSize.width)
        XCTAssertLessThanOrEqual(mapped.maxY, originalImageSize.height)
        XCTAssertGreaterThanOrEqual(mapped.width, 1)
        XCTAssertGreaterThanOrEqual(mapped.height, 1)
    }

    func testOriginalRectInPreviewIncludesDeviceFrameScreenRect() {
        let originalImageSize = CGSize(width: 400, height: 842)
        var styling = StylingOptions.default
        styling.padding = EdgePadding(uniform: 40)
        styling.deviceFrame = DeviceFrame(type: .iPhone15Pro)

        let rect = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )
        guard let metadata = DeviceFrameService.metadata(for: .iPhone15Pro) else {
            return XCTFail("Expected iPhone 15 Pro metadata")
        }

        XCTAssertEqual(rect.origin.x, 40 + metadata.screenRect.origin.x, accuracy: 0.001)
        XCTAssertEqual(rect.origin.y, 40 + metadata.screenRect.origin.y, accuracy: 0.001)
        XCTAssertEqual(rect.width, metadata.screenRect.width, accuracy: 0.001)
        XCTAssertEqual(rect.height, metadata.screenRect.height, accuracy: 0.001)
    }

    func testOriginalRectInPreviewIncludesAspectRatioInsets() {
        let originalImageSize = CGSize(width: 400, height: 300)
        var styling = StylingOptions.default
        styling.padding = EdgePadding(uniform: 20)
        styling.aspectRatio = .square

        let rect = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )

        // Base canvas: 440x340. Square format expands to 440x440.
        XCTAssertEqual(rect.origin.x, 20, accuracy: 0.001)
        XCTAssertEqual(rect.origin.y, 70, accuracy: 0.001)
        XCTAssertEqual(rect.width, 400, accuracy: 0.001)
        XCTAssertEqual(rect.height, 300, accuracy: 0.001)
    }

    func testPointRoundTripWithoutPaddingPanOrZoom() {
        let originalImageSize = CGSize(width: 1000, height: 500)
        let previewImageSize = originalImageSize
        let containerSize = CGSize(width: 1200, height: 800)
        let fitScale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: previewImageSize,
            containerSize: containerSize
        )
        let previewRect = AnnotationCoordinateMapper.previewRect(
            previewImageSize: previewImageSize,
            containerSize: containerSize,
            totalScale: fitScale,
            panOffset: .zero
        )

        var styling = StylingOptions.default
        styling.padding = .none
        styling.deviceFrame = nil
        let originalInPreview = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )

        let originalPoint = CGPoint(x: 760, y: 210)
        let canvasPoint = AnnotationCoordinateMapper.originalImagePointToCanvasPoint(
            originalImagePoint: originalPoint,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )
        let mappedBack = AnnotationCoordinateMapper.canvasPointToOriginalImagePoint(
            canvasPoint: canvasPoint,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )

        assertPointsEqual(mappedBack, originalPoint, accuracy: 0.001)
    }

    func testPointRoundTripWithZoomPanAndPadding() {
        let originalImageSize = CGSize(width: 1200, height: 900)
        let padding = EdgePadding(top: 30, leading: 50, bottom: 70, trailing: 10)
        let previewImageSize = CGSize(
            width: originalImageSize.width + padding.leading + padding.trailing,
            height: originalImageSize.height + padding.top + padding.bottom
        )
        let containerSize = CGSize(width: 1600, height: 1200)
        let fitScale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: previewImageSize,
            containerSize: containerSize
        )
        let totalScale = fitScale * 1.8
        let previewRect = AnnotationCoordinateMapper.previewRect(
            previewImageSize: previewImageSize,
            containerSize: containerSize,
            totalScale: totalScale,
            panOffset: CGSize(width: 140, height: -85)
        )

        var styling = StylingOptions.default
        styling.padding = padding
        styling.deviceFrame = nil
        let originalInPreview = AnnotationCoordinateMapper.originalImageRectInPreview(
            originalImageSize: originalImageSize,
            styling: styling
        )

        let originalPoint = CGPoint(x: 260, y: 740)
        let canvasPoint = AnnotationCoordinateMapper.originalImagePointToCanvasPoint(
            originalImagePoint: originalPoint,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )
        let mappedBack = AnnotationCoordinateMapper.canvasPointToOriginalImagePoint(
            canvasPoint: canvasPoint,
            previewRect: previewRect,
            previewImageSize: previewImageSize,
            originalImageRectInPreview: originalInPreview,
            originalImageSize: originalImageSize
        )

        assertPointsEqual(mappedBack, originalPoint, accuracy: 0.001)
    }

    private func assertRectsEqual(_ lhs: CGRect, _ rhs: CGRect, accuracy: CGFloat) {
        XCTAssertEqual(lhs.origin.x, rhs.origin.x, accuracy: accuracy)
        XCTAssertEqual(lhs.origin.y, rhs.origin.y, accuracy: accuracy)
        XCTAssertEqual(lhs.width, rhs.width, accuracy: accuracy)
        XCTAssertEqual(lhs.height, rhs.height, accuracy: accuracy)
    }

    private func assertPointsEqual(_ lhs: CGPoint, _ rhs: CGPoint, accuracy: CGFloat) {
        XCTAssertEqual(lhs.x, rhs.x, accuracy: accuracy)
        XCTAssertEqual(lhs.y, rhs.y, accuracy: accuracy)
    }
}
