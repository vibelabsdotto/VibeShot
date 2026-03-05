import SwiftUI
import PrettyShotCore
#if os(iOS)
import StoreKit
#endif

/// Sheet for configuring and performing export
public struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: EditorViewModel

    @State private var exportOptions: ExportOptions
    @State private var isExporting = false
    @State private var exportError: String?
    @State private var exportSuccess = false

    #if os(iOS)
    @Environment(\.requestReview) private var requestReview
    @State private var reviewManager = AppReviewManager()
    #endif

    public init(
        viewModel: EditorViewModel,
        preferences: ExportPreferences = ExportPreferences()
    ) {
        self.viewModel = viewModel
        _exportOptions = State(initialValue: preferences.loadDefaultExportOptions())
    }

    public var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Preview
                previewSection

                Divider()

                // Options
                optionsSection

                Divider()

                // Actions
                actionsSection
            }
            .navigationTitle("Export")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            #endif
        }
        .frame(minWidth: 400, minHeight: 500)
        #if os(macOS)
        .background(Theme.Colors.background)
        .preferredColorScheme(.dark)
        .tint(.accentColor)
        #endif
        .alert("Export Failed", isPresented: .init(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK") { exportError = nil }
        } message: {
            if let error = exportError {
                Text(error)
            }
        }
    }

    // MARK: - Preview Section

    private var previewSection: some View {
        ZStack {
            Theme.Colors.tertiaryBackground

            if let image = viewModel.previewImage {
                Image(platformImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(Theme.Dimensions.padding)
            }
        }
        .frame(height: 200)
    }

    // MARK: - Options Section

    private var optionsSection: some View {
        Form {
            // Format
            Section("Format") {
                Picker("Format", selection: $exportOptions.format) {
                    ForEach(ExportFormat.allCases, id: \.self) { format in
                        Text(format.displayName).tag(format)
                    }
                }
                .pickerStyle(.segmented)

                if exportOptions.format == .jpeg || exportOptions.format == .heic {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Quality")
                            Spacer()
                            Text("\(Int(exportOptions.quality * 100))%")
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        Slider(value: $exportOptions.quality, in: 0.1...1.0)
                    }
                }
            }
            #if os(macOS)
            .listRowBackground(Theme.Colors.secondaryBackground)
            #endif

            // Size
            Section("Size") {
                Picker("Scale", selection: $exportOptions.scale) {
                    Text("1x").tag(CGFloat(1.0))
                    Text("2x (Retina)").tag(CGFloat(2.0))
                    Text("3x").tag(CGFloat(3.0))
                }

                if let image = viewModel.previewImage {
                    let outputSize = calculateOutputSize(image.size)
                    HStack {
                        Text("Output Size")
                        Spacer()
                        Text("\(Int(outputSize.width)) × \(Int(outputSize.height)) px")
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                }
            }
            #if os(macOS)
            .listRowBackground(Theme.Colors.secondaryBackground)
            #endif

            // Presets
            Section("Quick Presets") {
                Button {
                    exportOptions = .highQualityPNG
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("High Quality PNG")
                                .font(.headline)
                            Text("Lossless, best for documentation")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        Spacer()
                        if exportOptions == .highQualityPNG {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Theme.Colors.accent)
                        }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    exportOptions = .webOptimized
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Web Optimized")
                                .font(.headline)
                            Text("Smaller file size for web")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        Spacer()
                        if exportOptions == .webOptimized {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Theme.Colors.accent)
                        }
                    }
                }
                .buttonStyle(.plain)

                Button {
                    exportOptions = .socialMedia
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Social Media")
                                .font(.headline)
                            Text("Optimized for sharing")
                                .font(.caption)
                                .foregroundStyle(Theme.Colors.secondaryText)
                        }
                        Spacer()
                        if exportOptions == .socialMedia {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Theme.Colors.accent)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            #if os(macOS)
            .listRowBackground(Theme.Colors.secondaryBackground)
            #endif
        }
        .formStyle(.grouped)
        #if os(macOS)
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.background)
        .tint(.accentColor)
        #endif
    }

    // MARK: - Actions Section

    private var actionsSection: some View {
        HStack(spacing: Theme.Dimensions.spacing) {
            #if os(macOS)
            Button("Cancel") {
                dismiss()
            }
            .buttonStyle(SecondaryButtonStyle())
            #endif

            Spacer()

            Button {
                Task {
                    await copyToClipboard()
                }
            } label: {
                Label("Copy", systemImage: "doc.on.doc")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isExporting)

            Button {
                Task {
                    await shareImage()
                }
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(isExporting)

            Button {
                Task {
                    await saveImage()
                }
            } label: {
                if isExporting {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    Label("Save", systemImage: "square.and.arrow.down")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(isExporting)
        }
        .padding(Theme.Dimensions.padding)
        #if os(macOS)
        .background(Theme.Colors.secondaryBackground)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.Colors.border)
                .frame(height: 1)
        }
        #endif
    }

    // MARK: - Helper Methods

    private func calculateOutputSize(_ size: CGSize) -> CGSize {
        CGSize(
            width: size.width * exportOptions.scale,
            height: size.height * exportOptions.scale
        )
    }

    #if os(iOS)
    private func trackSuccessfulExport() {
        if reviewManager.recordSuccessfulExport() {
            reviewManager.markReviewRequested()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                requestReview()
            }
        }
    }
    #endif

    private func copyToClipboard() async {
        isExporting = true
        defer { isExporting = false }

        do {
            try await viewModel.copyToClipboard()
            exportSuccess = true
            #if os(iOS)
            trackSuccessfulExport()
            #endif
            dismiss()
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func shareImage() async {
        isExporting = true
        defer { isExporting = false }

        do {
            let url = try await viewModel.createShareFile(options: exportOptions)

            #if os(iOS)
            await MainActor.run {
                let activityVC = UIActivityViewController(
                    activityItems: [url],
                    applicationActivities: nil
                )

                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let window = windowScene.windows.first,
                   let rootVC = window.rootViewController {
                    rootVC.present(activityVC, animated: true)
                }
            }
            #else
            await MainActor.run {
                let picker = NSSharingServicePicker(items: [url])
                if let window = NSApp.keyWindow,
                   let contentView = window.contentView {
                    picker.show(
                        relativeTo: contentView.bounds,
                        of: contentView,
                        preferredEdge: .minY
                    )
                }
            }
            #endif
        } catch {
            exportError = error.localizedDescription
        }
    }

    private func saveImage() async {
        isExporting = true
        defer { isExporting = false }

        do {
            let result = try await viewModel.export(options: exportOptions)

            #if os(iOS)
            // Save to photo library
            guard let image = UIImage(data: result.data) else {
                exportError = "Failed to create image from data"
                return
            }
            UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
            exportSuccess = true
            trackSuccessfulExport()
            dismiss()
            #else
            // Show save panel
            await MainActor.run {
                let panel = NSSavePanel()
                panel.allowedContentTypes = [result.format.utType]
                panel.nameFieldStringValue = "PrettyShot-\(UUID().uuidString.prefix(8)).\(result.format.fileExtension)"

                if panel.runModal() == .OK, let url = panel.url {
                    do {
                        try result.data.write(to: url)
                        exportSuccess = true
                        dismiss()
                    } catch {
                        exportError = error.localizedDescription
                    }
                }
            }
            #endif
        } catch {
            exportError = error.localizedDescription
        }
    }
}

// MARK: - UTType Extension

#if os(macOS)
import UniformTypeIdentifiers

extension ExportFormat {
    var utType: UTType {
        switch self {
        case .png: return .png
        case .jpeg: return .jpeg
        case .heic: return .heic
        }
    }
}
#endif

#Preview {
    ExportSheet(viewModel: EditorViewModel())
}
