import Foundation

/// Top-level mode for the shared editor control deck.
enum EditorControlMode: String, CaseIterable {
    case settings
    case annotate

    var title: String {
        switch self {
        case .settings: return "Settings"
        case .annotate: return "Annotate"
        }
    }

    var iconName: String {
        switch self {
        case .settings: return "slider.horizontal.3"
        case .annotate: return "pencil.tip"
        }
    }
}

/// Style sections shown in the first control bar when in settings mode.
enum EditorStyleSection: String, CaseIterable {
    case presets
    case format
    case background
    case corners
    case border
    case shadow
    case padding
    case noise
    case frame

    var title: String {
        switch self {
        case .presets: return "Presets"
        case .format: return "Format"
        case .background: return "Background"
        case .corners: return "Corners"
        case .border: return "Border"
        case .shadow: return "Shadow"
        case .padding: return "Padding"
        case .noise: return "Noise"
        case .frame: return "Frame"
        }
    }

    var iconName: String {
        switch self {
        case .presets: return "sparkles"
        case .format: return "aspectratio"
        case .background: return "rectangle.fill"
        case .corners: return "squareshape.squareshape.dotted"
        case .border: return "line.3.horizontal"
        case .shadow: return "shadow"
        case .padding: return "arrow.up.left.and.arrow.down.right"
        case .noise: return "dot.radiowaves.right"
        case .frame: return "iphone"
        }
    }
}

enum EditorControlState {
    static let defaultStyleSection: EditorStyleSection = .presets

    static func sanitizedStyleSection(
        _ styleSection: EditorStyleSection?,
        for mode: EditorControlMode
    ) -> EditorStyleSection? {
        switch mode {
        case .settings:
            return styleSection ?? defaultStyleSection
        case .annotate:
            return nil
        }
    }
}
