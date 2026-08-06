import XCTest
import CoreGraphics
@testable import VibeShotCore

final class AnnotationCoordinateMapperTests: XCTestCase {

    func testFitScaleFitsContainerMinusInset() {
        // Image 200x100, container 240x140, inset 40 -> available 200x100 -> scale 1
        let scale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: CGSize(width: 200, height: 100),
            containerSize: CGSize(width: 240, height: 140)
        )
        XCTAssertEqual(scale, 1.0, accuracy: 0.0001)
    }

    func testFitScaleShrinksOversizedImage() {
        let scale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: CGSize(width: 400, height: 200),
            containerSize: CGSize(width: 240, height: 140)
        )
        XCTAssertEqual(scale, 0.5, accuracy: 0.0001)
    }

    func testFitScaleZeroImageReturnsOne() {
        let scale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: .zero,
            containerSize: CGSize(width: 240, height: 140)
        )
        XCTAssertEqual(scale, 1.0)
    }

    func testPreviewRectCentersContentWithoutPan() {
        let rect = AnnotationCoordinateMapper.previewRect(
            previewImageSize: CGSize(width: 100, height: 100),
            containerSize: CGSize(width: 200, height: 200),
            totalScale: 1.0,
            panOffset: .zero
        )
        XCTAssertEqual(rect.origin.x, 50, accuracy: 0.0001)
        XCTAssertEqual(rect.origin.y, 50, accuracy: 0.0001)
        XCTAssertEqual(rect.width, 100, accuracy: 0.0001)
    }

    func testCanvasRectMapsToOriginalImageCoordinates() {
        // Preview shows a 200x100 image 1:1; original image is 2x (400x200).
        let imageRect = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
            canvasRect: CGRect(x: 50, y: 25, width: 100, height: 50),
            previewRect: CGRect(x: 0, y: 0, width: 200, height: 100),
            previewImageSize: CGSize(width: 200, height: 100),
            originalImageRectInPreview: CGRect(x: 0, y: 0, width: 200, height: 100),
            originalImageSize: CGSize(width: 400, height: 200)
        )
        XCTAssertEqual(imageRect.origin.x, 100, accuracy: 0.0001)
        XCTAssertEqual(imageRect.origin.y, 50, accuracy: 0.0001)
        XCTAssertEqual(imageRect.width, 200, accuracy: 0.0001)
        XCTAssertEqual(imageRect.height, 100, accuracy: 0.0001)
    }

    func testCanvasRectWithDegenerateInputReturnsZero() {
        let imageRect = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
            canvasRect: CGRect(x: 50, y: 25, width: 100, height: 50),
            previewRect: .zero,
            previewImageSize: CGSize(width: 200, height: 100),
            originalImageRectInPreview: CGRect(x: 0, y: 0, width: 200, height: 100),
            originalImageSize: CGSize(width: 400, height: 200)
        )
        XCTAssertEqual(imageRect, .zero)
    }
}
