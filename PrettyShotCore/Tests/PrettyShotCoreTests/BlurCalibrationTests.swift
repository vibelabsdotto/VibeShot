import XCTest
import CoreGraphics
@testable import PrettyShotCore

final class BlurCalibrationTests: XCTestCase {

    func testDefaultAnnotationRadiusMapsToExpectedExportAndLiveValues() {
        XCTAssertEqual(BlurCalibration.exportGaussianRadius(from: 64), 14.08, accuracy: 0.001)
        XCTAssertEqual(BlurCalibration.livePreviewRadius(from: 64), 11.52, accuracy: 0.001)
    }

    func testZeroAnnotationRadiusClampsToMinimumValues() {
        XCTAssertEqual(BlurCalibration.exportGaussianRadius(from: 0), 4.0, accuracy: 0.001)
        XCTAssertEqual(BlurCalibration.livePreviewRadius(from: 0), 3.0, accuracy: 0.001)
    }

    func testLargeAnnotationRadiusClampsToMaximumValues() {
        XCTAssertEqual(BlurCalibration.exportGaussianRadius(from: 1_000), 30.0, accuracy: 0.001)
        XCTAssertEqual(BlurCalibration.livePreviewRadius(from: 1_000), 24.0, accuracy: 0.001)
    }

    func testExportAndLiveMappingsAreMonotonic() {
        let values: [CGFloat] = [0, 1, 10, 64, 100, 1_000]

        for (lhs, rhs) in zip(values, values.dropFirst()) {
            XCTAssertLessThanOrEqual(
                BlurCalibration.exportGaussianRadius(from: lhs),
                BlurCalibration.exportGaussianRadius(from: rhs)
            )
            XCTAssertLessThanOrEqual(
                BlurCalibration.livePreviewRadius(from: lhs),
                BlurCalibration.livePreviewRadius(from: rhs)
            )
        }
    }
}
