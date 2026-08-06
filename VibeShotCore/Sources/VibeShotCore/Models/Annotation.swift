import Foundation
import CoreGraphics

/// Represents an annotation that can be applied to a screenshot
public struct Annotation: Identifiable, Sendable, Hashable, Codable {
    public let id: UUID
    public var type: AnnotationType
    public var frame: CGRect
    public var color: AnnotationColor
    public var properties: AnnotationProperties
    /// Optional directional geometry in original-image coordinates (SwiftUI axis).
    /// Used by directional tools such as line/arrow to preserve drag intent.
    public var startPoint: CGPoint?
    public var endPoint: CGPoint?
    /// Optional freehand points in original-image coordinates (SwiftUI axis).
    public var pathPoints: [CGPoint]?

    public init(
        id: UUID = UUID(),
        type: AnnotationType,
        frame: CGRect,
        color: AnnotationColor = .red,
        properties: AnnotationProperties = .default,
        startPoint: CGPoint? = nil,
        endPoint: CGPoint? = nil,
        pathPoints: [CGPoint]? = nil
    ) {
        self.id = id
        self.type = type
        self.frame = frame
        self.color = color
        self.properties = properties
        self.startPoint = startPoint
        self.endPoint = endPoint
        self.pathPoints = pathPoints
    }
}

/// Types of annotations available
public enum AnnotationType: String, Sendable, Hashable, CaseIterable, Codable {
    case underline
    case highlight
    case redact
    case blur
    case strikethrough
    case text
    case rectangle
    case arrow
    case circle
    case line
    case freehand

    public var displayName: String {
        switch self {
        case .underline: return "Underline"
        case .highlight: return "Highlight"
        case .redact: return "Redact"
        case .blur: return "Blur"
        case .strikethrough: return "Strikethrough"
        case .text: return "Text"
        case .rectangle: return "Rectangle"
        case .arrow: return "Arrow"
        case .circle: return "Circle"
        case .line: return "Line"
        case .freehand: return "Freehand"
        }
    }

    public var iconName: String {
        switch self {
        case .underline: return "underline"
        case .highlight: return "highlighter"
        case .redact: return "rectangle.fill"
        case .blur: return "drop.fill"
        case .strikethrough: return "strikethrough"
        case .text: return "textformat"
        case .rectangle: return "rectangle"
        case .arrow: return "arrow.right"
        case .circle: return "circle"
        case .line: return "line.diagonal"
        case .freehand: return "pencil.tip"
        }
    }

    /// Whether this annotation type works with OCR-detected text
    public var requiresTextDetection: Bool {
        switch self {
        case .underline, .highlight, .redact, .strikethrough:
            return true
        case .blur, .text, .rectangle, .arrow, .circle, .line, .freehand:
            return false
        }
    }
}

/// Color options for annotations
public struct AnnotationColor: Sendable, Hashable, Codable {
    public let red: CGFloat
    public let green: CGFloat
    public let blue: CGFloat
    public let alpha: CGFloat

    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat = 1.0) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    // MARK: - Preset Colors

    public static let red = AnnotationColor(red: 1.0, green: 0.23, blue: 0.19)
    public static let orange = AnnotationColor(red: 1.0, green: 0.58, blue: 0.0)
    public static let yellow = AnnotationColor(red: 1.0, green: 0.8, blue: 0.0)
    public static let green = AnnotationColor(red: 0.2, green: 0.78, blue: 0.35)
    public static let blue = AnnotationColor(red: 0.0, green: 0.48, blue: 1.0)
    public static let purple = AnnotationColor(red: 0.69, green: 0.32, blue: 0.87)
    public static let black = AnnotationColor(red: 0.0, green: 0.0, blue: 0.0)
    public static let white = AnnotationColor(red: 1.0, green: 1.0, blue: 1.0)

    /// Highlight-specific colors with transparency
    public static let highlightYellow = AnnotationColor(red: 1.0, green: 0.95, blue: 0.0, alpha: 0.4)
    public static let highlightGreen = AnnotationColor(red: 0.0, green: 1.0, blue: 0.0, alpha: 0.4)
    public static let highlightPink = AnnotationColor(red: 1.0, green: 0.0, blue: 0.5, alpha: 0.4)
    public static let highlightBlue = AnnotationColor(red: 0.0, green: 0.7, blue: 1.0, alpha: 0.4)

    public static let presets: [AnnotationColor] = [
        .red, .orange, .yellow, .green, .blue, .purple, .black, .white
    ]

    public static let highlightPresets: [AnnotationColor] = [
        .highlightYellow, .highlightGreen, .highlightPink, .highlightBlue
    ]
}

/// Additional properties for annotations
public struct AnnotationProperties: Sendable, Hashable, Codable {
    public var strokeWidth: CGFloat
    public var fontSize: CGFloat
    public var fontName: String
    public var text: String?
    public var blurRadius: CGFloat
    public var arrowHeadSize: CGFloat
    public var isFilled: Bool

    public init(
        strokeWidth: CGFloat = 3.0,
        fontSize: CGFloat = 16.0,
        fontName: String = "SF Pro",
        text: String? = nil,
        blurRadius: CGFloat = 64.0,
        arrowHeadSize: CGFloat = 15.0,
        isFilled: Bool = false
    ) {
        self.strokeWidth = strokeWidth
        self.fontSize = fontSize
        self.fontName = fontName
        self.text = text
        self.blurRadius = blurRadius
        self.arrowHeadSize = arrowHeadSize
        self.isFilled = isFilled
    }

    public static let `default` = AnnotationProperties()
    public static let strokeWidthRange: ClosedRange<CGFloat> = 1...24
}
