import Foundation
import CoreGraphics
import PrettyShotCore

/// Shared export preference access for iOS and macOS.
public struct ExportPreferences {
    public static let defaultExportFormatKey = "defaultExportFormat"
    public static let defaultExportQualityKey = "defaultExportQuality"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func loadDefaultExportOptions() -> ExportOptions {
        let formatRawValue = defaults.string(forKey: Self.defaultExportFormatKey) ?? ""
        let format = ExportFormat(rawValue: formatRawValue) ?? .png

        let storedQuality = defaults.object(forKey: Self.defaultExportQualityKey) as? Double
        let fallbackQuality = Double(ExportOptions.default.quality)
        let quality = clampQuality(CGFloat(storedQuality ?? fallbackQuality))

        return ExportOptions(
            format: format,
            quality: quality,
            scale: ExportOptions.default.scale,
            maxDimension: ExportOptions.default.maxDimension
        )
    }

    public func saveDefaultExportOptions(format: ExportFormat, quality: CGFloat) {
        defaults.set(format.rawValue, forKey: Self.defaultExportFormatKey)
        defaults.set(Double(clampQuality(quality)), forKey: Self.defaultExportQualityKey)
    }

    public func resetDefaultExportOptions() {
        saveDefaultExportOptions(
            format: ExportOptions.default.format,
            quality: ExportOptions.default.quality
        )
    }

    private func clampQuality(_ quality: CGFloat) -> CGFloat {
        min(1.0, max(0.1, quality))
    }
}
