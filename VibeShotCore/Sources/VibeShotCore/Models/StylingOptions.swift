import Foundation
import CoreGraphics

/// Represents all styling options for a screenshot
public struct StylingOptions: Sendable, Hashable {
    public var background: CanvasBackground
    public var cornerRadius: CGFloat
    public var shadow: CanvasShadow
    public var deviceFrame: DeviceFrame?
    public var padding: EdgePadding
    public var aspectRatio: AspectRatio?
    public var showWatermark: Bool
    public var noiseIntensity: CGFloat

    public init(
        background: CanvasBackground = .solidColor(.white),
        cornerRadius: CGFloat = 12.0,
        shadow: CanvasShadow = .medium,
        deviceFrame: DeviceFrame? = nil,
        padding: EdgePadding = .default,
        aspectRatio: AspectRatio? = nil,
        showWatermark: Bool = true,
        noiseIntensity: CGFloat = 0.0
    ) {
        self.background = background
        self.cornerRadius = cornerRadius
        self.shadow = shadow
        self.deviceFrame = deviceFrame
        self.padding = padding
        self.aspectRatio = aspectRatio
        self.showWatermark = showWatermark
        self.noiseIntensity = noiseIntensity
    }

    public static let `default` = StylingOptions()
}

// MARK: - Background Styles

/// Canvas background style (renamed to avoid SwiftUI.BackgroundStyle conflict)
public enum CanvasBackground: Sendable, Hashable {
    case solidColor(AnnotationColor)
    case gradient(GradientStyle)
    // Legacy only: existing documents may still contain wallpaper values.
    case wallpaper(WallpaperType)
    case transparent

    public static let presets: [CanvasBackground] = {
        var result: [CanvasBackground] = [.solidColor(.white), .solidColor(.black)]
        result += GradientStyle.presets.map { .gradient($0) }
        result.append(.transparent)
        return result
    }()
}

public struct GradientStyle: Sendable, Hashable {
    public let colors: [AnnotationColor]
    public let startPoint: CGPoint
    public let endPoint: CGPoint
    public let name: String

    public init(colors: [AnnotationColor], startPoint: CGPoint, endPoint: CGPoint, name: String) {
        self.colors = colors
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.name = name
    }

    // MARK: - Preset Gradients

    public static let oceanBlue = GradientStyle(
        colors: [
            AnnotationColor(red: 0.04, green: 0.84, blue: 1.00),
            AnnotationColor(red: 0.00, green: 0.55, blue: 1.00),
            AnnotationColor(red: 0.10, green: 0.28, blue: 0.98),
            AnnotationColor(red: 0.36, green: 0.16, blue: 0.88)
        ],
        startPoint: CGPoint(x: 0.05, y: 0.05),
        endPoint: CGPoint(x: 0.95, y: 0.90),
        name: "Ocean Blue"
    )

    public static let sunset = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.79, blue: 0.23),
            AnnotationColor(red: 1.00, green: 0.51, blue: 0.26),
            AnnotationColor(red: 0.98, green: 0.28, blue: 0.44),
            AnnotationColor(red: 0.85, green: 0.19, blue: 0.63),
            AnnotationColor(red: 0.43, green: 0.20, blue: 0.92)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.20),
        endPoint: CGPoint(x: 1.00, y: 0.80),
        name: "Sunset"
    )

    public static let forest = GradientStyle(
        colors: [
            AnnotationColor(red: 0.22, green: 0.98, blue: 0.56),
            AnnotationColor(red: 0.07, green: 0.78, blue: 0.60),
            AnnotationColor(red: 0.03, green: 0.53, blue: 0.40),
            AnnotationColor(red: 0.02, green: 0.28, blue: 0.23)
        ],
        startPoint: CGPoint(x: 0.10, y: 0.00),
        endPoint: CGPoint(x: 0.85, y: 1.00),
        name: "Forest"
    )

    public static let purple = GradientStyle(
        colors: [
            AnnotationColor(red: 0.52, green: 0.30, blue: 1.00),
            AnnotationColor(red: 0.74, green: 0.24, blue: 1.00),
            AnnotationColor(red: 0.96, green: 0.24, blue: 0.86),
            AnnotationColor(red: 0.35, green: 0.12, blue: 0.90),
            AnnotationColor(red: 0.18, green: 0.08, blue: 0.54)
        ],
        startPoint: CGPoint(x: 0.15, y: 0.00),
        endPoint: CGPoint(x: 0.85, y: 1.00),
        name: "Purple"
    )

    public static let tropical = GradientStyle(
        colors: [
            AnnotationColor(red: 0.00, green: 0.91, blue: 0.89),
            AnnotationColor(red: 0.00, green: 0.72, blue: 1.00),
            AnnotationColor(red: 0.20, green: 0.50, blue: 1.00),
            AnnotationColor(red: 0.70, green: 0.36, blue: 1.00)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.40),
        endPoint: CGPoint(x: 1.00, y: 0.60),
        name: "Tropical"
    )

    public static let aurora = GradientStyle(
        colors: [
            AnnotationColor(red: 0.28, green: 1.00, blue: 0.73),
            AnnotationColor(red: 0.00, green: 0.89, blue: 1.00),
            AnnotationColor(red: 0.02, green: 0.57, blue: 1.00),
            AnnotationColor(red: 0.44, green: 0.31, blue: 1.00),
            AnnotationColor(red: 1.00, green: 0.24, blue: 0.83)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Aurora"
    )

    public static let ember = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.92, blue: 0.23),
            AnnotationColor(red: 1.00, green: 0.64, blue: 0.18),
            AnnotationColor(red: 1.00, green: 0.35, blue: 0.19),
            AnnotationColor(red: 0.92, green: 0.14, blue: 0.38),
            AnnotationColor(red: 0.58, green: 0.09, blue: 0.56)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.85),
        endPoint: CGPoint(x: 1.00, y: 0.15),
        name: "Ember"
    )

    public static let neonPulse = GradientStyle(
        colors: [
            AnnotationColor(red: 0.00, green: 1.00, blue: 0.76),
            AnnotationColor(red: 0.00, green: 0.86, blue: 1.00),
            AnnotationColor(red: 0.12, green: 0.53, blue: 1.00),
            AnnotationColor(red: 0.63, green: 0.18, blue: 1.00),
            AnnotationColor(red: 1.00, green: 0.18, blue: 0.67)
        ],
        startPoint: CGPoint(x: 0.05, y: 0.10),
        endPoint: CGPoint(x: 0.95, y: 0.90),
        name: "Neon Pulse"
    )

    public static let solarFlare = GradientStyle(
        colors: [
            AnnotationColor(red: 0.92, green: 0.12, blue: 0.28),
            AnnotationColor(red: 1.00, green: 0.36, blue: 0.23),
            AnnotationColor(red: 1.00, green: 0.62, blue: 0.22),
            AnnotationColor(red: 1.00, green: 0.84, blue: 0.28)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Solar Flare"
    )

    // MARK: - New Gradient Presets

    public static let midnightBlue = GradientStyle(
        colors: [
            AnnotationColor(red: 0.05, green: 0.05, blue: 0.20),
            AnnotationColor(red: 0.15, green: 0.10, blue: 0.45),
            AnnotationColor(red: 0.35, green: 0.15, blue: 0.60)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Midnight Blue"
    )

    public static let rosegold = GradientStyle(
        colors: [
            AnnotationColor(red: 0.96, green: 0.76, blue: 0.76),
            AnnotationColor(red: 0.90, green: 0.72, blue: 0.56),
            AnnotationColor(red: 0.98, green: 0.80, blue: 0.66)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Rosegold"
    )

    public static let arctic = GradientStyle(
        colors: [
            AnnotationColor(red: 0.70, green: 0.88, blue: 0.98),
            AnnotationColor(red: 0.95, green: 0.97, blue: 1.00),
            AnnotationColor(red: 0.72, green: 0.94, blue: 0.96)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.10),
        endPoint: CGPoint(x: 1.00, y: 0.90),
        name: "Arctic"
    )

    public static let lavender = GradientStyle(
        colors: [
            AnnotationColor(red: 0.72, green: 0.64, blue: 0.90),
            AnnotationColor(red: 0.80, green: 0.68, blue: 0.88),
            AnnotationColor(red: 0.76, green: 0.72, blue: 0.94)
        ],
        startPoint: CGPoint(x: 0.10, y: 0.00),
        endPoint: CGPoint(x: 0.90, y: 1.00),
        name: "Lavender"
    )

    public static let citrus = GradientStyle(
        colors: [
            AnnotationColor(red: 0.60, green: 0.90, blue: 0.20),
            AnnotationColor(red: 1.00, green: 0.92, blue: 0.23),
            AnnotationColor(red: 1.00, green: 0.60, blue: 0.15)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.50),
        endPoint: CGPoint(x: 1.00, y: 0.50),
        name: "Citrus"
    )

    public static let deepOcean = GradientStyle(
        colors: [
            AnnotationColor(red: 0.03, green: 0.03, blue: 0.08),
            AnnotationColor(red: 0.04, green: 0.10, blue: 0.30),
            AnnotationColor(red: 0.06, green: 0.28, blue: 0.35)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Deep Ocean"
    )

    public static let cottonCandy = GradientStyle(
        colors: [
            AnnotationColor(red: 0.98, green: 0.76, blue: 0.85),
            AnnotationColor(red: 0.76, green: 0.82, blue: 0.98),
            AnnotationColor(red: 0.85, green: 0.76, blue: 0.98)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Cotton Candy"
    )

    public static let volcanic = GradientStyle(
        colors: [
            AnnotationColor(red: 0.35, green: 0.04, blue: 0.04),
            AnnotationColor(red: 0.80, green: 0.18, blue: 0.08),
            AnnotationColor(red: 0.10, green: 0.05, blue: 0.05)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Volcanic"
    )

    public static let mint = GradientStyle(
        colors: [
            AnnotationColor(red: 0.60, green: 0.95, blue: 0.84),
            AnnotationColor(red: 0.40, green: 0.88, blue: 0.86),
            AnnotationColor(red: 0.30, green: 0.82, blue: 0.90)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.20),
        endPoint: CGPoint(x: 1.00, y: 0.80),
        name: "Mint"
    )

    public static let peach = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.85, blue: 0.72),
            AnnotationColor(red: 0.98, green: 0.65, blue: 0.55),
            AnnotationColor(red: 0.96, green: 0.50, blue: 0.45)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Peach"
    )

    public static let galaxy = GradientStyle(
        colors: [
            AnnotationColor(red: 0.22, green: 0.05, blue: 0.42),
            AnnotationColor(red: 0.65, green: 0.12, blue: 0.55),
            AnnotationColor(red: 0.10, green: 0.08, blue: 0.40),
            AnnotationColor(red: 0.05, green: 0.03, blue: 0.12)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Galaxy"
    )

    public static let goldenHour = GradientStyle(
        colors: [
            AnnotationColor(red: 0.95, green: 0.78, blue: 0.30),
            AnnotationColor(red: 0.98, green: 0.55, blue: 0.22),
            AnnotationColor(red: 0.90, green: 0.35, blue: 0.40)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.30),
        endPoint: CGPoint(x: 1.00, y: 0.70),
        name: "Golden Hour"
    )

    public static let dusk = GradientStyle(
        colors: [
            AnnotationColor(red: 0.85, green: 0.45, blue: 0.55),
            AnnotationColor(red: 0.40, green: 0.22, blue: 0.65),
            AnnotationColor(red: 0.15, green: 0.10, blue: 0.35)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Dusk"
    )

    public static let moonstone = GradientStyle(
        colors: [
            AnnotationColor(red: 0.82, green: 0.84, blue: 0.90),
            AnnotationColor(red: 0.65, green: 0.70, blue: 0.82),
            AnnotationColor(red: 0.50, green: 0.55, blue: 0.72)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Moonstone"
    )

    public static let berry = GradientStyle(
        colors: [
            AnnotationColor(red: 0.72, green: 0.10, blue: 0.40),
            AnnotationColor(red: 0.55, green: 0.08, blue: 0.55),
            AnnotationColor(red: 0.30, green: 0.05, blue: 0.45)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Berry"
    )

    public static let sahara = GradientStyle(
        colors: [
            AnnotationColor(red: 0.92, green: 0.82, blue: 0.58),
            AnnotationColor(red: 0.85, green: 0.65, blue: 0.42),
            AnnotationColor(red: 0.72, green: 0.48, blue: 0.32)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.50),
        endPoint: CGPoint(x: 1.00, y: 0.50),
        name: "Sahara"
    )

    public static let velvet = GradientStyle(
        colors: [
            AnnotationColor(red: 0.12, green: 0.08, blue: 0.18),
            AnnotationColor(red: 0.25, green: 0.12, blue: 0.35),
            AnnotationColor(red: 0.10, green: 0.05, blue: 0.15)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Velvet"
    )

    public static let coralReef = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.50, blue: 0.45),
            AnnotationColor(red: 0.95, green: 0.35, blue: 0.55),
            AnnotationColor(red: 0.20, green: 0.80, blue: 0.80)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Coral Reef"
    )

    public static let slate = GradientStyle(
        colors: [
            AnnotationColor(red: 0.22, green: 0.24, blue: 0.28),
            AnnotationColor(red: 0.32, green: 0.34, blue: 0.38),
            AnnotationColor(red: 0.18, green: 0.20, blue: 0.24)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Slate"
    )

    public static let blossom = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.88, blue: 0.92),
            AnnotationColor(red: 0.98, green: 0.75, blue: 0.82),
            AnnotationColor(red: 0.95, green: 0.65, blue: 0.75)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Blossom"
    )

    public static let electric = GradientStyle(
        colors: [
            AnnotationColor(red: 0.00, green: 0.95, blue: 0.90),
            AnnotationColor(red: 0.10, green: 0.50, blue: 1.00),
            AnnotationColor(red: 0.90, green: 0.10, blue: 0.90)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.50),
        endPoint: CGPoint(x: 1.00, y: 0.50),
        name: "Electric"
    )

    public static let obsidian = GradientStyle(
        colors: [
            AnnotationColor(red: 0.06, green: 0.06, blue: 0.10),
            AnnotationColor(red: 0.10, green: 0.10, blue: 0.18),
            AnnotationColor(red: 0.04, green: 0.04, blue: 0.08)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Obsidian"
    )

    public static let honey = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.88, blue: 0.40),
            AnnotationColor(red: 0.95, green: 0.70, blue: 0.25),
            AnnotationColor(red: 0.88, green: 0.52, blue: 0.18)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Honey"
    )

    public static let serenity = GradientStyle(
        colors: [
            AnnotationColor(red: 0.78, green: 0.82, blue: 0.98),
            AnnotationColor(red: 0.70, green: 0.78, blue: 0.95),
            AnnotationColor(red: 0.82, green: 0.75, blue: 0.92)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Serenity"
    )

    // MARK: - Pastel Gradients

    public static let cloudNine = GradientStyle(
        colors: [
            AnnotationColor(red: 0.96, green: 0.96, blue: 1.00),
            AnnotationColor(red: 0.85, green: 0.90, blue: 0.98),
            AnnotationColor(red: 0.75, green: 0.85, blue: 0.97)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Cloud Nine"
    )

    public static let bubblegum = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.70, blue: 0.85),
            AnnotationColor(red: 0.95, green: 0.50, blue: 0.75),
            AnnotationColor(red: 0.90, green: 0.35, blue: 0.65)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Bubblegum"
    )

    public static let pistachio = GradientStyle(
        colors: [
            AnnotationColor(red: 0.80, green: 0.94, blue: 0.75),
            AnnotationColor(red: 0.65, green: 0.88, blue: 0.62),
            AnnotationColor(red: 0.50, green: 0.80, blue: 0.55)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.20),
        endPoint: CGPoint(x: 1.00, y: 0.80),
        name: "Pistachio"
    )

    // MARK: - Neon/Cyberpunk Gradients

    public static let cyberPunk = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.00, blue: 0.60),
            AnnotationColor(red: 0.70, green: 0.00, blue: 0.90),
            AnnotationColor(red: 0.20, green: 0.00, blue: 1.00),
            AnnotationColor(red: 0.00, green: 0.80, blue: 1.00)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Cyberpunk"
    )

    public static let toxicGreen = GradientStyle(
        colors: [
            AnnotationColor(red: 0.20, green: 1.00, blue: 0.30),
            AnnotationColor(red: 0.00, green: 0.85, blue: 0.50),
            AnnotationColor(red: 0.00, green: 0.55, blue: 0.45),
            AnnotationColor(red: 0.00, green: 0.30, blue: 0.35)
        ],
        startPoint: CGPoint(x: 0.10, y: 0.00),
        endPoint: CGPoint(x: 0.90, y: 1.00),
        name: "Toxic Green"
    )

    public static let neonNight = GradientStyle(
        colors: [
            AnnotationColor(red: 0.05, green: 0.02, blue: 0.15),
            AnnotationColor(red: 0.20, green: 0.05, blue: 0.40),
            AnnotationColor(red: 0.50, green: 0.10, blue: 0.60),
            AnnotationColor(red: 0.80, green: 0.15, blue: 0.50)
        ],
        startPoint: CGPoint(x: 0.00, y: 1.00),
        endPoint: CGPoint(x: 1.00, y: 0.00),
        name: "Neon Night"
    )

    // MARK: - Nature Gradients

    public static let springMeadow = GradientStyle(
        colors: [
            AnnotationColor(red: 0.55, green: 0.92, blue: 0.35),
            AnnotationColor(red: 0.75, green: 0.95, blue: 0.45),
            AnnotationColor(red: 0.95, green: 0.95, blue: 0.55)
        ],
        startPoint: CGPoint(x: 0.00, y: 1.00),
        endPoint: CGPoint(x: 1.00, y: 0.00),
        name: "Spring Meadow"
    )

    public static let autumnLeaves = GradientStyle(
        colors: [
            AnnotationColor(red: 0.85, green: 0.30, blue: 0.10),
            AnnotationColor(red: 0.92, green: 0.50, blue: 0.15),
            AnnotationColor(red: 0.75, green: 0.25, blue: 0.12),
            AnnotationColor(red: 0.50, green: 0.15, blue: 0.08)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Autumn Leaves"
    )

    public static let lagoon = GradientStyle(
        colors: [
            AnnotationColor(red: 0.10, green: 0.85, blue: 0.80),
            AnnotationColor(red: 0.05, green: 0.65, blue: 0.75),
            AnnotationColor(red: 0.02, green: 0.45, blue: 0.60)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Lagoon"
    )

    // MARK: - Metallic Gradients

    public static let chrome = GradientStyle(
        colors: [
            AnnotationColor(red: 0.75, green: 0.77, blue: 0.80),
            AnnotationColor(red: 0.90, green: 0.91, blue: 0.92),
            AnnotationColor(red: 0.60, green: 0.62, blue: 0.66),
            AnnotationColor(red: 0.85, green: 0.86, blue: 0.88)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Chrome"
    )

    public static let bronze = GradientStyle(
        colors: [
            AnnotationColor(red: 0.80, green: 0.58, blue: 0.35),
            AnnotationColor(red: 0.70, green: 0.45, blue: 0.25),
            AnnotationColor(red: 0.85, green: 0.65, blue: 0.42)
        ],
        startPoint: CGPoint(x: 0.50, y: 0.00),
        endPoint: CGPoint(x: 0.50, y: 1.00),
        name: "Bronze"
    )

    // MARK: - Dark Gradients

    public static let charcoal = GradientStyle(
        colors: [
            AnnotationColor(red: 0.12, green: 0.12, blue: 0.14),
            AnnotationColor(red: 0.20, green: 0.20, blue: 0.22),
            AnnotationColor(red: 0.08, green: 0.08, blue: 0.10)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Charcoal"
    )

    public static let stormCloud = GradientStyle(
        colors: [
            AnnotationColor(red: 0.18, green: 0.22, blue: 0.30),
            AnnotationColor(red: 0.30, green: 0.35, blue: 0.45),
            AnnotationColor(red: 0.12, green: 0.15, blue: 0.22)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.30),
        endPoint: CGPoint(x: 1.00, y: 0.70),
        name: "Storm Cloud"
    )

    // MARK: - Multi-Color Gradients

    public static let rainbow = GradientStyle(
        colors: [
            AnnotationColor(red: 1.00, green: 0.20, blue: 0.20),
            AnnotationColor(red: 1.00, green: 0.65, blue: 0.15),
            AnnotationColor(red: 1.00, green: 0.95, blue: 0.20),
            AnnotationColor(red: 0.20, green: 0.85, blue: 0.40),
            AnnotationColor(red: 0.15, green: 0.55, blue: 1.00),
            AnnotationColor(red: 0.55, green: 0.20, blue: 0.90)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.50),
        endPoint: CGPoint(x: 1.00, y: 0.50),
        name: "Rainbow"
    )

    public static let prism = GradientStyle(
        colors: [
            AnnotationColor(red: 0.95, green: 0.75, blue: 0.80),
            AnnotationColor(red: 0.80, green: 0.80, blue: 0.95),
            AnnotationColor(red: 0.70, green: 0.92, blue: 0.90),
            AnnotationColor(red: 0.90, green: 0.95, blue: 0.70)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Prism"
    )

    public static let twilight = GradientStyle(
        colors: [
            AnnotationColor(red: 0.08, green: 0.08, blue: 0.25),
            AnnotationColor(red: 0.20, green: 0.15, blue: 0.45),
            AnnotationColor(red: 0.55, green: 0.25, blue: 0.50),
            AnnotationColor(red: 0.90, green: 0.45, blue: 0.45),
            AnnotationColor(red: 1.00, green: 0.70, blue: 0.50)
        ],
        startPoint: CGPoint(x: 0.50, y: 1.00),
        endPoint: CGPoint(x: 0.50, y: 0.00),
        name: "Twilight"
    )

    public static let glacierBlue = GradientStyle(
        colors: [
            AnnotationColor(red: 0.55, green: 0.78, blue: 0.95),
            AnnotationColor(red: 0.35, green: 0.60, blue: 0.88),
            AnnotationColor(red: 0.20, green: 0.42, blue: 0.78)
        ],
        startPoint: CGPoint(x: 0.00, y: 0.00),
        endPoint: CGPoint(x: 1.00, y: 1.00),
        name: "Glacier Blue"
    )

    public static let presets: [GradientStyle] = [
        .oceanBlue,
        .sunset,
        .forest,
        .purple,
        .tropical,
        .aurora,
        .ember,
        .neonPulse,
        .solarFlare,
        .midnightBlue,
        .rosegold,
        .arctic,
        .lavender,
        .citrus,
        .deepOcean,
        .cottonCandy,
        .volcanic,
        .mint,
        .peach,
        .galaxy,
        .goldenHour,
        .dusk,
        .moonstone,
        .berry,
        .sahara,
        .velvet,
        .coralReef,
        .slate,
        .blossom,
        .electric,
        .obsidian,
        .honey,
        .serenity,
        .cloudNine,
        .bubblegum,
        .pistachio,
        .cyberPunk,
        .toxicGreen,
        .neonNight,
        .springMeadow,
        .autumnLeaves,
        .lagoon,
        .chrome,
        .bronze,
        .charcoal,
        .stormCloud,
        .rainbow,
        .prism,
        .twilight,
        .glacierBlue
    ]
}

public enum WallpaperType: String, Sendable, Hashable, CaseIterable {
    case mesh1 = "mesh_1"
    case mesh2 = "mesh_2"
    case mesh3 = "mesh_3"
    case abstract1 = "abstract_1"
    case abstract2 = "abstract_2"

    public var displayName: String {
        switch self {
        case .mesh1: return "Mesh 1"
        case .mesh2: return "Mesh 2"
        case .mesh3: return "Mesh 3"
        case .abstract1: return "Abstract 1"
        case .abstract2: return "Abstract 2"
        }
    }

    public var legacyFallbackGradient: GradientStyle {
        switch self {
        case .mesh1:
            return .aurora
        case .mesh2:
            return .sunset
        case .mesh3:
            return .oceanBlue
        case .abstract1:
            return .ember
        case .abstract2:
            return .purple
        }
    }
}

// MARK: - Shadow Style

/// Canvas shadow style (renamed to avoid SwiftUI.ShadowStyle conflict)
public struct CanvasShadow: Sendable, Hashable {
    public let radius: CGFloat
    public let offsetX: CGFloat
    public let offsetY: CGFloat
    public let opacity: CGFloat
    public let color: AnnotationColor

    public init(
        radius: CGFloat,
        offsetX: CGFloat = 0,
        offsetY: CGFloat = 4,
        opacity: CGFloat = 0.3,
        color: AnnotationColor = .black
    ) {
        self.radius = radius
        self.offsetX = offsetX
        self.offsetY = offsetY
        self.opacity = opacity
        self.color = color
    }

    public static let none = CanvasShadow(radius: 0, offsetY: 0, opacity: 0)
    public static let light = CanvasShadow(radius: 8, offsetY: 4, opacity: 0.15)
    public static let medium = CanvasShadow(radius: 16, offsetY: 8, opacity: 0.25)
    public static let heavy = CanvasShadow(radius: 32, offsetY: 16, opacity: 0.35)

    public static let presets: [CanvasShadow] = [.none, .light, .medium, .heavy]
}

// MARK: - Device Frame

public struct DeviceFrame: Sendable, Hashable {
    public let type: DeviceFrameType

    public init(type: DeviceFrameType) {
        self.type = type
    }
}

public enum DeviceFrameType: String, Sendable, Hashable, CaseIterable {
    case phone = "phone"
    case mac = "mac"

    public var displayName: String {
        switch self {
        case .phone: return "Phone"
        case .mac: return "Mac"
        }
    }
}

// MARK: - Edge Padding

public struct EdgePadding: Sendable, Hashable {
    public var top: CGFloat
    public var leading: CGFloat
    public var bottom: CGFloat
    public var trailing: CGFloat

    public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {
        self.top = top
        self.leading = leading
        self.bottom = bottom
        self.trailing = trailing
    }

    public init(uniform: CGFloat) {
        self.top = uniform
        self.leading = uniform
        self.bottom = uniform
        self.trailing = uniform
    }

    public init(horizontal: CGFloat, vertical: CGFloat) {
        self.top = vertical
        self.leading = horizontal
        self.bottom = vertical
        self.trailing = horizontal
    }

    public static let `default` = EdgePadding(uniform: 100)
    public static let none = EdgePadding(uniform: 0)
    public static let small = EdgePadding(uniform: 50)
    public static let large = EdgePadding(uniform: 150)
}

// MARK: - Aspect Ratio

public enum AspectRatio: String, Sendable, Hashable, CaseIterable {
    case square = "1:1"
    case portrait3x4 = "3:4"
    case portrait4x5 = "4:5"
    case landscape16x9 = "16:9"
    case portrait9x16 = "9:16"
    case landscape4x3 = "4:3"
    case original = "original"

    public var displayName: String {
        switch self {
        case .square: return "Square (1:1)"
        case .portrait3x4: return "Portrait (3:4)"
        case .portrait4x5: return "Insta Story (4:5)"
        case .landscape16x9: return "Landscape (16:9)"
        case .portrait9x16: return "Portrait (9:16)"
        case .landscape4x3: return "Landscape (4:3)"
        case .original: return "Original"
        }
    }

    public var shortLabel: String {
        switch self {
        case .square: return "1:1"
        case .portrait3x4: return "3:4"
        case .portrait4x5: return "4:5"
        case .landscape16x9: return "16:9"
        case .portrait9x16: return "Story"
        case .landscape4x3: return "4:3"
        case .original: return "Original"
        }
    }

    public var ratio: CGFloat? {
        switch self {
        case .square: return 1.0
        case .portrait3x4: return 3.0 / 4.0
        case .portrait4x5: return 4.0 / 5.0
        case .landscape16x9: return 16.0 / 9.0
        case .portrait9x16: return 9.0 / 16.0
        case .landscape4x3: return 4.0 / 3.0
        case .original: return nil
        }
    }

    public static let mobileEditorPresets: [AspectRatio] = [
        .portrait4x5,
        .portrait3x4,
        .square,
        .landscape4x3,
        .landscape16x9,
        .original
    ]
}

// MARK: - Style Preset

public struct StylePreset: Sendable, Hashable, Identifiable {
    public let id: String
    public let name: String
    public let deviceFrame: DeviceFrame?
    public let background: CanvasBackground
    public let aspectRatio: AspectRatio?

    public init(id: String, name: String, deviceFrame: DeviceFrame?, background: CanvasBackground, aspectRatio: AspectRatio? = nil) {
        self.id = id
        self.name = name
        self.deviceFrame = deviceFrame
        self.background = background
        self.aspectRatio = aspectRatio
    }

    public static let presets: [StylePreset] = [
        // Phone presets
        StylePreset(id: "phone_ocean", name: "Ocean", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.oceanBlue)),
        StylePreset(id: "phone_sunset", name: "Sunset", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.sunset)),
        StylePreset(id: "phone_purple", name: "Purple", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.purple)),
        StylePreset(id: "phone_tropical", name: "Tropical", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.tropical)),
        StylePreset(id: "phone_aurora", name: "Aurora", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.aurora)),
        StylePreset(id: "phone_ember", name: "Ember", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.ember)),
        StylePreset(id: "phone_neonpulse", name: "Neon Pulse", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.neonPulse)),
        StylePreset(id: "phone_solarflare", name: "Solar Flare", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.solarFlare)),
        StylePreset(id: "phone_citrus", name: "Citrus", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.citrus)),
        StylePreset(id: "phone_goldenhour", name: "Golden Hour", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.goldenHour)),
        StylePreset(id: "phone_dusk", name: "Dusk", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.dusk)),
        StylePreset(id: "phone_coralreef", name: "Coral Reef", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.coralReef)),
        StylePreset(id: "phone_electric", name: "Electric", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.electric)),
        StylePreset(id: "phone_cyberpunk", name: "Cyberpunk", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.cyberPunk)),
        StylePreset(id: "phone_toxicgreen", name: "Toxic Green", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.toxicGreen)),
        StylePreset(id: "phone_rainbow", name: "Rainbow", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.rainbow)),
        StylePreset(id: "phone_twilight", name: "Twilight", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.twilight)),
        // Phone with aspect ratios (additional picks)
        StylePreset(id: "phone_midnight_story", name: "Midnight Story", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.midnightBlue), aspectRatio: .portrait9x16),
        StylePreset(id: "phone_cottoncandy_post", name: "Cotton Candy Post", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.cottonCandy), aspectRatio: .portrait4x5),
        StylePreset(id: "phone_galaxy_sq", name: "Galaxy Square", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.galaxy), aspectRatio: .square),
        StylePreset(id: "phone_glacierblue_34", name: "Glacier Portrait", deviceFrame: DeviceFrame(type: .phone), background: .gradient(.glacierBlue), aspectRatio: .portrait3x4),

        // Mac presets
        StylePreset(id: "mac_ocean", name: "Ocean", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.oceanBlue)),
        StylePreset(id: "mac_sunset", name: "Sunset", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.sunset)),
        StylePreset(id: "mac_purple", name: "Purple", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.purple)),
        StylePreset(id: "mac_tropical", name: "Tropical", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.tropical)),
        StylePreset(id: "mac_aurora", name: "Aurora", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.aurora)),
        StylePreset(id: "mac_ember", name: "Ember", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.ember)),
        StylePreset(id: "mac_neonpulse", name: "Neon Pulse", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.neonPulse)),
        StylePreset(id: "mac_solarflare", name: "Solar Flare", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.solarFlare)),
        StylePreset(id: "mac_citrus", name: "Citrus", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.citrus)),
        StylePreset(id: "mac_goldenhour", name: "Golden Hour", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.goldenHour)),
        StylePreset(id: "mac_dusk", name: "Dusk", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.dusk)),
        StylePreset(id: "mac_coralreef", name: "Coral Reef", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.coralReef)),
        StylePreset(id: "mac_electric", name: "Electric", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.electric)),
        StylePreset(id: "mac_cyberpunk", name: "Cyberpunk", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.cyberPunk)),
        StylePreset(id: "mac_toxicgreen", name: "Toxic Green", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.toxicGreen)),
        StylePreset(id: "mac_rainbow", name: "Rainbow", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.rainbow)),
        StylePreset(id: "mac_twilight", name: "Twilight", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.twilight)),
        // Mac with aspect ratios (additional picks)
        StylePreset(id: "mac_midnight_169", name: "Midnight Wide", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.midnightBlue), aspectRatio: .landscape16x9),
        StylePreset(id: "mac_cottoncandy_43", name: "Cotton Candy Classic", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.cottonCandy), aspectRatio: .landscape4x3),
        StylePreset(id: "mac_galaxy_sq", name: "Galaxy Square", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.galaxy), aspectRatio: .square),
        StylePreset(id: "mac_glacierblue_169", name: "Glacier Wide", deviceFrame: DeviceFrame(type: .mac), background: .gradient(.glacierBlue), aspectRatio: .landscape16x9),
    ]

    public enum Category: String, CaseIterable {
        case phone = "Phone"
        case mac = "Mac"
    }

    public var category: Category {
        switch deviceFrame?.type {
        case .mac: return .mac
        default: return .phone
        }
    }

    public static func presets(for category: Category) -> [StylePreset] {
        presets.filter { $0.category == category }
    }
}
