import SwiftUI
import PrettyShotCore

/// iOS settings sheet for persisted default export options.
public struct ExportDefaultsSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var format: ExportFormat
    @State private var quality: CGFloat

    private let preferences: ExportPreferences

    public init(preferences: ExportPreferences = ExportPreferences()) {
        self.preferences = preferences
        let options = preferences.loadDefaultExportOptions()
        _format = State(initialValue: options.format)
        _quality = State(initialValue: options.quality)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Default Format") {
                    Picker("Format", selection: $format) {
                        ForEach(ExportFormat.allCases, id: \.self) { format in
                            Text(format.displayName).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if format != .png {
                    Section("Default Quality") {
                        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
                            HStack {
                                Text("Quality")
                                Spacer()
                                Text("\(Int(clampedQuality * 100))%")
                                    .foregroundStyle(Theme.Colors.secondaryText)
                            }
                            Slider(value: $quality, in: 0.1...1.0)
                        }
                    }
                }

                Section {
                    Button("Reset to Defaults") {
                        let defaults = ExportOptions.default
                        format = defaults.format
                        quality = defaults.quality
                    }
                }
            }
            .navigationTitle("Export Defaults")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        preferences.saveDefaultExportOptions(
                            format: format,
                            quality: clampedQuality
                        )
                        dismiss()
                    }
                }
            }
        }
    }

    private var clampedQuality: CGFloat {
        min(1.0, max(0.1, quality))
    }
}
