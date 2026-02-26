import XCTest
@testable import PrettyShotCore

final class AnnotationTests: XCTestCase {

    func testAnnotationCreation() {
        let annotation = Annotation(
            type: .highlight,
            frame: CGRect(x: 10, y: 20, width: 100, height: 30),
            color: .highlightYellow
        )

        XCTAssertEqual(annotation.type, .highlight)
        XCTAssertEqual(annotation.frame.origin.x, 10)
        XCTAssertEqual(annotation.frame.size.width, 100)
    }

    func testAnnotationTypeRequiresTextDetection() {
        XCTAssertTrue(AnnotationType.underline.requiresTextDetection)
        XCTAssertTrue(AnnotationType.highlight.requiresTextDetection)
        XCTAssertTrue(AnnotationType.redact.requiresTextDetection)
        XCTAssertTrue(AnnotationType.strikethrough.requiresTextDetection)

        XCTAssertFalse(AnnotationType.blur.requiresTextDetection)
        XCTAssertFalse(AnnotationType.rectangle.requiresTextDetection)
        XCTAssertFalse(AnnotationType.arrow.requiresTextDetection)
        XCTAssertFalse(AnnotationType.freehand.requiresTextDetection)
    }

    func testAnnotationColorPresets() {
        XCTAssertEqual(AnnotationColor.presets.count, 8)
        XCTAssertEqual(AnnotationColor.highlightPresets.count, 4)
    }

    func testAnnotationPropertiesDefaults() {
        let props = AnnotationProperties.default

        XCTAssertEqual(props.strokeWidth, 3.0)
        XCTAssertEqual(props.fontSize, 16.0)
        XCTAssertEqual(props.blurRadius, 64.0)
        XCTAssertFalse(props.isFilled)
    }

    func testAnnotationDirectionalPointsDefaultAndAssignment() {
        let defaultAnnotation = Annotation(
            type: .line,
            frame: CGRect(x: 0, y: 0, width: 10, height: 10)
        )
        XCTAssertNil(defaultAnnotation.startPoint)
        XCTAssertNil(defaultAnnotation.endPoint)

        let directionalAnnotation = Annotation(
            type: .arrow,
            frame: CGRect(x: 10, y: 20, width: 100, height: 120),
            startPoint: CGPoint(x: 15, y: 130),
            endPoint: CGPoint(x: 110, y: 30)
        )
        XCTAssertEqual(directionalAnnotation.startPoint, CGPoint(x: 15, y: 130))
        XCTAssertEqual(directionalAnnotation.endPoint, CGPoint(x: 110, y: 30))
    }

    func testAnnotationDecodingLegacyPayloadWithoutPathPointsDefaultsToNil() throws {
        let legacy = LegacyAnnotationPayload(
            id: UUID(),
            type: .line,
            frame: CGRect(x: 20, y: 30, width: 60, height: 80),
            color: .blue,
            properties: AnnotationProperties(strokeWidth: 4),
            startPoint: CGPoint(x: 20, y: 30),
            endPoint: CGPoint(x: 80, y: 110)
        )

        let data = try JSONEncoder().encode(legacy)
        let decoded = try JSONDecoder().decode(Annotation.self, from: data)

        XCTAssertEqual(decoded.type, .line)
        XCTAssertNil(decoded.pathPoints)
    }

    func testAnnotationCodableRoundTripWithFreehandPathPoints() throws {
        let original = Annotation(
            type: .freehand,
            frame: CGRect(x: 4, y: 6, width: 50, height: 22),
            color: .green,
            properties: AnnotationProperties(strokeWidth: 7),
            pathPoints: [
                CGPoint(x: 4, y: 6),
                CGPoint(x: 20, y: 12),
                CGPoint(x: 54, y: 28)
            ]
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Annotation.self, from: data)

        XCTAssertEqual(decoded.type, .freehand)
        XCTAssertEqual(decoded.frame, original.frame)
        XCTAssertEqual(decoded.pathPoints, original.pathPoints)
    }
}

private struct LegacyAnnotationPayload: Codable {
    let id: UUID
    let type: AnnotationType
    let frame: CGRect
    let color: AnnotationColor
    let properties: AnnotationProperties
    let startPoint: CGPoint?
    let endPoint: CGPoint?
}

final class StylingOptionsTests: XCTestCase {

    func testDefaultStylingOptions() {
        let styling = StylingOptions.default

        XCTAssertEqual(styling.cornerRadius, 12.0)
        XCTAssertNil(styling.deviceFrame)
        XCTAssertNil(styling.aspectRatio)
    }

    func testGradientPresetsCountAndColorStops() {
        XCTAssertGreaterThanOrEqual(GradientStyle.presets.count, 8)

        for preset in GradientStyle.presets {
            XCTAssertGreaterThanOrEqual(
                preset.colors.count,
                4,
                "Expected \(preset.name) to include at least four color stops"
            )
        }
    }

    func testCanvasBackgroundPresetsDoNotIncludeWallpaper() {
        let includesWallpaper = CanvasBackground.presets.contains { background in
            if case .wallpaper = background {
                return true
            }
            return false
        }

        XCTAssertFalse(includesWallpaper)
    }

    func testWallpaperLegacyFallbackUsesRichGradients() {
        for wallpaperType in WallpaperType.allCases {
            XCTAssertGreaterThanOrEqual(wallpaperType.legacyFallbackGradient.colors.count, 4)
        }
    }

    func testShadowPresets() {
        XCTAssertEqual(CanvasShadow.none.radius, 0)
        XCTAssertEqual(CanvasShadow.light.radius, 8)
        XCTAssertEqual(CanvasShadow.medium.radius, 16)
        XCTAssertEqual(CanvasShadow.heavy.radius, 32)
    }

    func testEdgePaddingUniform() {
        let padding = EdgePadding(uniform: 20)

        XCTAssertEqual(padding.top, 20)
        XCTAssertEqual(padding.leading, 20)
        XCTAssertEqual(padding.bottom, 20)
        XCTAssertEqual(padding.trailing, 20)
    }

    func testAspectRatioValues() {
        XCTAssertEqual(AspectRatio.square.ratio, 1.0)
        XCTAssertEqual(AspectRatio.portrait3x4.ratio, 3.0 / 4.0)
        XCTAssertEqual(AspectRatio.portrait9x16.ratio, 9.0 / 16.0)
        XCTAssertNil(AspectRatio.original.ratio)
    }

    func testMobileEditorPresetsContainRequestedFormats() {
        XCTAssertEqual(
            AspectRatio.mobileEditorPresets,
            [.portrait4x5, .portrait3x4, .square, .landscape4x3, .landscape16x9, .original]
        )
    }

    func testDeviceFrameTypeCategories() {
        XCTAssertTrue(DeviceFrameType.iPhone15Pro.isPhone)
        XCTAssertFalse(DeviceFrameType.iPhone15Pro.isMac)

        XCTAssertTrue(DeviceFrameType.macBookPro16.isMac)
        XCTAssertFalse(DeviceFrameType.macBookPro16.isPhone)
    }
}
