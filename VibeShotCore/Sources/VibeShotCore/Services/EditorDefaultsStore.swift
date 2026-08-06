import Foundation
import CoreGraphics

public struct EditorDefaults: Sendable, Equatable {
    public var strokeWidth: CGFloat
    public var padding: EdgePadding
    public var showWatermark: Bool

    public init(
        strokeWidth: CGFloat = AnnotationProperties.default.strokeWidth,
        padding: EdgePadding = .default,
        showWatermark: Bool = true
    ) {
        self.strokeWidth = strokeWidth
        self.padding = padding
        self.showWatermark = showWatermark
    }
}

public protocol EditorDefaultsStoring {
    func loadDefaults() -> EditorDefaults
    func saveStrokeWidth(_ strokeWidth: CGFloat)
    func savePadding(_ padding: EdgePadding)
    func saveShowWatermark(_ show: Bool)
}

public final class UserDefaultsEditorDefaultsStore: EditorDefaultsStoring {
    private enum Keys {
        static let strokeWidth = "editor.defaults.annotation.strokeWidth"
        static let paddingTop = "editor.defaults.padding.top"
        static let paddingLeading = "editor.defaults.padding.leading"
        static let paddingBottom = "editor.defaults.padding.bottom"
        static let paddingTrailing = "editor.defaults.padding.trailing"
        static let showWatermark = "editor.defaults.showWatermark"
    }

    private let userDefaults: UserDefaults

    public init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    public func loadDefaults() -> EditorDefaults {
        let strokeWidth = userDefaults.object(forKey: Keys.strokeWidth)
            .map { _ in CGFloat(userDefaults.double(forKey: Keys.strokeWidth)) }
            ?? AnnotationProperties.default.strokeWidth

        let showWatermark = userDefaults.object(forKey: Keys.showWatermark) == nil
            ? true
            : userDefaults.bool(forKey: Keys.showWatermark)

        return EditorDefaults(
            strokeWidth: strokeWidth,
            padding: loadPadding() ?? .default,
            showWatermark: showWatermark
        )
    }

    public func saveStrokeWidth(_ strokeWidth: CGFloat) {
        userDefaults.set(Double(strokeWidth), forKey: Keys.strokeWidth)
    }

    public func savePadding(_ padding: EdgePadding) {
        userDefaults.set(Double(padding.top), forKey: Keys.paddingTop)
        userDefaults.set(Double(padding.leading), forKey: Keys.paddingLeading)
        userDefaults.set(Double(padding.bottom), forKey: Keys.paddingBottom)
        userDefaults.set(Double(padding.trailing), forKey: Keys.paddingTrailing)
    }

    public func saveShowWatermark(_ show: Bool) {
        userDefaults.set(show, forKey: Keys.showWatermark)
    }

    private func loadPadding() -> EdgePadding? {
        guard
            let top = userDefaults.object(forKey: Keys.paddingTop) as? Double,
            let leading = userDefaults.object(forKey: Keys.paddingLeading) as? Double,
            let bottom = userDefaults.object(forKey: Keys.paddingBottom) as? Double,
            let trailing = userDefaults.object(forKey: Keys.paddingTrailing) as? Double
        else {
            return nil
        }

        return EdgePadding(
            top: CGFloat(top),
            leading: CGFloat(leading),
            bottom: CGFloat(bottom),
            trailing: CGFloat(trailing)
        )
    }
}
