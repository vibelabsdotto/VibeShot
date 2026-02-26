import SwiftUI
import PrettyShotCore

/// App-wide theme and styling constants.
public enum Theme {

    // MARK: - Raw Token Values

    enum TokenHex {
        enum Light {
            static let background = "#ffffff"
            static let card = "#f9f8f7"
            static let secondary = "#f5f5f5"
            static let text = "#0a0a0a"
            static let textSecondary = "#737373"
            static let accent = "#4cb211"
            static let accentForeground = "#ffffff"
            static let border = "#e5e5e5"
            static let tabBar = "#ffffff"
            static let tabBarInactive = "#737373"
        }

        enum Dark {
            static let background = "#191919"
            static let card = "#202020"
            static let secondary = "#2a2a2a"
            static let text = "#fafafa"
            static let textSecondary = "#a3a3a3"
            static let accent = "#5bc91a"
            static let accentForeground = "#ffffff"
            static let border = "#262626"
            static let tabBar = "#191919"
            static let tabBarInactive = "#737373"
        }
    }

    // MARK: - Colors

    public enum Colors {
        public static let accent = Color(light: Color(hex: TokenHex.Light.accent), dark: Color(hex: TokenHex.Dark.accent))
        public static let accentForeground = Color(light: Color(hex: TokenHex.Light.accentForeground), dark: Color(hex: TokenHex.Dark.accentForeground))

        public static let background = Color(light: Color(hex: TokenHex.Light.background), dark: Color(hex: TokenHex.Dark.background))
        public static let secondaryBackground = Color(light: Color(hex: TokenHex.Light.card), dark: Color(hex: TokenHex.Dark.card))
        public static let tertiaryBackground = Color(light: Color(hex: TokenHex.Light.secondary), dark: Color(hex: TokenHex.Dark.secondary))

        public static let text = Color(light: Color(hex: TokenHex.Light.text), dark: Color(hex: TokenHex.Dark.text))
        public static let secondaryText = Color(light: Color(hex: TokenHex.Light.textSecondary), dark: Color(hex: TokenHex.Dark.textSecondary))

        public static let border = Color(light: Color(hex: TokenHex.Light.border), dark: Color(hex: TokenHex.Dark.border))
        public static let shadow = Color.black.opacity(0.14)

        public static let tabBarBackground = Color(light: Color(hex: TokenHex.Light.tabBar), dark: Color(hex: TokenHex.Dark.tabBar))
        public static let tabBarInactive = Color(light: Color(hex: TokenHex.Light.tabBarInactive), dark: Color(hex: TokenHex.Dark.tabBarInactive))

        // Tool colors
        public static let toolSelected = accent
        public static let toolDefault = secondaryText
    }

    // MARK: - Gradients

    public enum Gradients {
        /// Kept as API-compatible surface, now intentionally flat.
        public static var chrome: LinearGradient {
            LinearGradient(
                colors: [Colors.secondaryBackground, Colors.secondaryBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        }

        /// Kept as API-compatible surface, now intentionally flat.
        public static var panelSurface: LinearGradient {
            LinearGradient(
                colors: [Colors.secondaryBackground, Colors.secondaryBackground],
                startPoint: .top,
                endPoint: .bottom
            )
        }

        /// Kept as API-compatible surface, now intentionally flat.
        public static var canvasBackdrop: LinearGradient {
            LinearGradient(
                colors: [Colors.background, Colors.background],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    // MARK: - Dimensions

    public enum Dimensions {
        public static let toolbarHeight: CGFloat = 44
        public static let sidebarWidth: CGFloat = 280
        public static let panelCornerRadius: CGFloat = 12
        public static let buttonCornerRadius: CGFloat = 8
        public static let iconSize: CGFloat = 20
        public static let smallIconSize: CGFloat = 16

        public static let spacing: CGFloat = 12
        public static let smallSpacing: CGFloat = 8
        public static let tinySpacing: CGFloat = 4

        public static let padding: CGFloat = 16
        public static let smallPadding: CGFloat = 12

        #if os(iOS)
        public static let toolButtonSize: CGFloat = 44
        #else
        public static let toolButtonSize: CGFloat = 32
        #endif
    }

    // MARK: - Animations

    public enum Animations {
        public static let quick = Animation.easeInOut(duration: 0.15)
        public static let standard = Animation.easeInOut(duration: 0.25)
        public static let smooth = Animation.spring(response: 0.3, dampingFraction: 0.7)
    }
}

// MARK: - Color Extensions

extension Color {
    init(light: Color, dark: Color) {
        #if os(iOS)
        self.init(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(dark)
                : UIColor(light)
        })
        #else
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(dark)
                : NSColor(light)
        })
        #endif
    }

    init(hex: String) {
        let trimmed = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard trimmed.count == 6, let intValue = Int(trimmed, radix: 16) else {
            self = .black
            return
        }

        let red = Double((intValue >> 16) & 0xFF) / 255.0
        let green = Double((intValue >> 8) & 0xFF) / 255.0
        let blue = Double(intValue & 0xFF) / 255.0
        self = Color(red: red, green: green, blue: blue)
    }
}

// MARK: - AnnotationColor to SwiftUI Color

extension AnnotationColor {
    public var swiftUIColor: Color {
        Color(red: red, green: green, blue: blue, opacity: alpha)
    }
}

// MARK: - View Modifiers

public struct CardStyle: ViewModifier {
    public func body(content: Content) -> some View {
        content
            .background(Theme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
            .shadow(color: Theme.Colors.shadow, radius: 2, y: 1)
    }
}

public struct ToolButtonStyle: ButtonStyle {
    let isSelected: Bool

    public init(isSelected: Bool = false) {
        self.isSelected = isSelected
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: Theme.Dimensions.toolButtonSize, height: Theme.Dimensions.toolButtonSize)
            .background(
                RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                    .fill(isSelected ? Theme.Colors.toolSelected.opacity(0.2) : Color.clear)
            )
            .foregroundStyle(isSelected ? Theme.Colors.toolSelected : Theme.Colors.toolDefault)
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(Theme.Animations.quick, value: configuration.isPressed)
    }
}

public struct PrimaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, Theme.Dimensions.padding)
            .padding(.vertical, Theme.Dimensions.smallPadding)
            .background(Theme.Colors.accent)
            .foregroundStyle(Theme.Colors.accentForeground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(Theme.Animations.quick, value: configuration.isPressed)
    }
}

public struct SecondaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, Theme.Dimensions.padding)
            .padding(.vertical, Theme.Dimensions.smallPadding)
            .background(Theme.Colors.secondaryBackground)
            .foregroundStyle(Theme.Colors.text)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                    .stroke(Theme.Colors.border, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(Theme.Animations.quick, value: configuration.isPressed)
    }
}

// MARK: - View Extensions

extension View {
    public func cardStyle() -> some View {
        modifier(CardStyle())
    }
}
