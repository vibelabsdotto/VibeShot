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

    public init(
        background: CanvasBackground = .solidColor(.white),
        cornerRadius: CGFloat = 12.0,
        shadow: CanvasShadow = .medium,
        deviceFrame: DeviceFrame? = nil,
        padding: EdgePadding = .default,
        aspectRatio: AspectRatio? = nil
    ) {
        self.background = background
        self.cornerRadius = cornerRadius
        self.shadow = shadow
        self.deviceFrame = deviceFrame
        self.padding = padding
        self.aspectRatio = aspectRatio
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

    public static let presets: [CanvasBackground] = [
        .solidColor(.white),
        .solidColor(.black),
        .gradient(.oceanBlue),
        .gradient(.sunset),
        .gradient(.forest),
        .gradient(.aurora),
        .gradient(.ember),
        .transparent
    ]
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

    public static let presets: [GradientStyle] = [
        .oceanBlue,
        .sunset,
        .forest,
        .purple,
        .tropical,
        .aurora,
        .ember,
        .neonPulse,
        .solarFlare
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
    public let color: DeviceColor

    public init(type: DeviceFrameType, color: DeviceColor = .default) {
        self.type = type
        self.color = color
    }
}

public enum DeviceFrameType: String, Sendable, Hashable, CaseIterable {
    // iPhones
    case iPhone15Pro = "iphone_15_pro"
    case iPhone15 = "iphone_15"
    case iPhone14Pro = "iphone_14_pro"
    case iPhoneSE = "iphone_se"

    // iPads
    case iPadPro12 = "ipad_pro_12"
    case iPadPro11 = "ipad_pro_11"
    case iPadAir = "ipad_air"

    // Macs
    case macBookPro16 = "macbook_pro_16"
    case macBookPro14 = "macbook_pro_14"
    case macBookAir = "macbook_air"
    case iMac = "imac"
    case studioDisplay = "studio_display"

    public var displayName: String {
        switch self {
        case .iPhone15Pro: return "iPhone 15 Pro"
        case .iPhone15: return "iPhone 15"
        case .iPhone14Pro: return "iPhone 14 Pro"
        case .iPhoneSE: return "iPhone SE"
        case .iPadPro12: return "iPad Pro 12.9\""
        case .iPadPro11: return "iPad Pro 11\""
        case .iPadAir: return "iPad Air"
        case .macBookPro16: return "MacBook Pro 16\""
        case .macBookPro14: return "MacBook Pro 14\""
        case .macBookAir: return "MacBook Air"
        case .iMac: return "iMac"
        case .studioDisplay: return "Studio Display"
        }
    }

    public var isPhone: Bool {
        switch self {
        case .iPhone15Pro, .iPhone15, .iPhone14Pro, .iPhoneSE:
            return true
        default:
            return false
        }
    }

    public var isTablet: Bool {
        switch self {
        case .iPadPro12, .iPadPro11, .iPadAir:
            return true
        default:
            return false
        }
    }

    public var isMac: Bool {
        switch self {
        case .macBookPro16, .macBookPro14, .macBookAir, .iMac, .studioDisplay:
            return true
        default:
            return false
        }
    }
}

public enum DeviceColor: String, Sendable, Hashable, CaseIterable {
    case `default`
    case silver
    case spaceGray
    case gold
    case black
    case white
    case blue
    case pink

    public var displayName: String {
        switch self {
        case .default: return "Default"
        case .silver: return "Silver"
        case .spaceGray: return "Space Gray"
        case .gold: return "Gold"
        case .black: return "Black"
        case .white: return "White"
        case .blue: return "Blue"
        case .pink: return "Pink"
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
