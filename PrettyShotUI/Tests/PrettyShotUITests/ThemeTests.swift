import XCTest
import SwiftUI
@testable import PrettyShotUI
@testable import PrettyShotCore

final class ThemeTests: XCTestCase {
    func testExpoColorTokensAreMappedForLightAndDarkThemes() {
        XCTAssertEqual(Theme.TokenHex.Light.background, "#ffffff")
        XCTAssertEqual(Theme.TokenHex.Light.card, "#f9f8f7")
        XCTAssertEqual(Theme.TokenHex.Light.accent, "#0057D8")
        XCTAssertEqual(Theme.TokenHex.Light.border, "#e5e5e5")

        XCTAssertEqual(Theme.TokenHex.Dark.background, "#191919")
        XCTAssertEqual(Theme.TokenHex.Dark.card, "#202020")
        XCTAssertEqual(Theme.TokenHex.Dark.accent, "#0057D8")
        XCTAssertEqual(Theme.TokenHex.Dark.border, "#262626")
    }

    func testDarkSurfaceTokensRemainStableForPlatformParity() {
        XCTAssertEqual(Theme.TokenHex.Dark.secondary, "#2a2a2a")
        XCTAssertEqual(Theme.TokenHex.Dark.textSecondary, "#a3a3a3")
        XCTAssertEqual(Theme.TokenHex.Dark.tabBar, "#191919")
        XCTAssertEqual(Theme.TokenHex.Dark.tabBarInactive, "#737373")
    }

    func testDimensionsArePositive() {
        XCTAssertGreaterThan(Theme.Dimensions.toolbarHeight, 0)
        XCTAssertGreaterThan(Theme.Dimensions.sidebarWidth, 0)
        XCTAssertGreaterThan(Theme.Dimensions.panelCornerRadius, 0)
        XCTAssertGreaterThan(Theme.Dimensions.iconSize, 0)
    }

    func testAnnotationColorToSwiftUIColor() {
        let annotationColor = AnnotationColor.red
        let swiftUIColor = annotationColor.swiftUIColor

        // Just verify it doesn't crash and returns a Color
        XCTAssertNotNil(swiftUIColor)
    }

    func testHighlightColorsHaveAlpha() {
        let highlightColors = AnnotationColor.highlightPresets

        for color in highlightColors {
            XCTAssertLessThan(color.alpha, 1.0, "Highlight colors should be semi-transparent")
        }
    }
}
