import SwiftUI
import PrettyShotCore
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif
#if os(iOS)
import UIKit
#endif

/// Main editor screen combining all components.
public struct EditorScreen: View {
    @State private var viewModel = EditorViewModel()
    @State private var showingExportSheet = false
    @State private var showingExportDefaultsSheet = false
    @State private var dropTargeted = false
    @State private var controlMode: EditorControlMode = .settings
    @State private var selectedStyleSection: EditorStyleSection = EditorControlState.defaultStyleSection

    #if os(iOS)
    @State private var flowState = EditorFlowState()
    @State private var editorAlert: EditorAlert?
    #endif

    #if os(macOS)
    @State private var localKeyMonitor: Any?
    @State private var notificationObservers: [NSObjectProtocol] = []
    @State private var toastMessage: ToastMessage?
    @State private var showingExportSettings = false
    @State private var settingsFormat: String = UserDefaults.standard.string(forKey: ExportPreferences.defaultExportFormatKey) ?? "png"
    @State private var settingsQuality: Double = UserDefaults.standard.object(forKey: ExportPreferences.defaultExportQualityKey) as? Double ?? 1.0
    #endif

    public init() {}

    public init(viewModel: EditorViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    /// Initialize with a pre-loaded image.
    public init(image: PlatformImage) {
        let vm = EditorViewModel()
        _viewModel = State(initialValue: vm)
        Task { @MainActor in
            await vm.loadScreenshot(image)
        }
    }

    public var body: some View {
        #if os(iOS)
        iOSLayout
        #else
        macOSLayout
        #endif
    }

    // MARK: - macOS Layout

    #if os(macOS)
    private var macOSLayout: some View {
        VStack(spacing: 0) {
            ScreenshotCanvas(viewModel: viewModel)
                .onDrop(of: [.image, .fileURL], isTargeted: $dropTargeted) { providers in
                    handleDrop(providers: providers)
                }
                .overlay {
                    if dropTargeted {
                        dropTargetOverlay
                    }
                }

            Divider()

            EditorControlDeck(
                viewModel: viewModel,
                mode: $controlMode,
                selectedStyleSection: $selectedStyleSection
            )
        }
        .frame(minWidth: 900, minHeight: 650)
        .background(Theme.Colors.background.ignoresSafeArea())
        .tint(.accentColor)
        .toolbar {
            macOSWindowToolbar
        }
        .overlay {
            ToastOverlay(toast: $toastMessage)
        }
        .sheet(isPresented: $showingExportSheet) {
            ExportSheet(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .tint(.accentColor)
        }
        .onAppear {
            setupKeyboardShortcuts()
            setupNotificationObservers()
        }
        .onDisappear {
            teardownEventObservers()
        }
    }

    private func setupNotificationObservers() {
        guard notificationObservers.isEmpty else { return }

        let loadObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("loadImage"),
            object: nil,
            queue: .main
        ) { notification in
            if let image = notification.object as? NSImage {
                Task { @MainActor in
                    await viewModel.loadScreenshot(image)
                }
            }
        }

        let exportObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("showExportSheet"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                if viewModel.document != nil {
                    showingExportSheet = true
                }
            }
        }

        let undoObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("undoInEditor"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                if viewModel.canUndo {
                    viewModel.undo()
                }
            }
        }

        let redoObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("redoInEditor"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                if viewModel.canRedo {
                    viewModel.redo()
                }
            }
        }

        let quickSaveObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("quickSave"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                await quickSave()
            }
        }

        let quickCopyObserver = NotificationCenter.default.addObserver(
            forName: Notification.Name("quickCopy"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                await quickCopy()
            }
        }

        notificationObservers = [loadObserver, exportObserver, undoObserver, redoObserver, quickSaveObserver, quickCopyObserver]
    }

    @ToolbarContentBuilder
    private var macOSWindowToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button {
                showingExportSettings.toggle()
            } label: {
                Image(systemName: "gear")
            }
            .controlSize(.regular)
            .help("Export Settings")
            .popover(isPresented: $showingExportSettings) {
                exportSettingsPopover
            }
            .padding(.leading, 6)

            Button {
                NotificationCenter.default.post(name: .showFeatureRequests, object: nil)
            } label: {
                Image(systemName: "lightbulb")
            }
            .controlSize(.regular)
            .help("Feature Requests")

            Rectangle()
                .fill(.quaternary)
                .frame(width: 1, height: 16)

            Button {
                viewModel.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .controlSize(.regular)
            .disabled(!viewModel.canUndo)
            .help("Undo")

            Button {
                viewModel.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .controlSize(.regular)
            .disabled(!viewModel.canRedo)
            .help("Redo")

            Rectangle()
                .fill(.quaternary)
                .frame(width: 1, height: 16)

            Button {
                showingExportSheet = true
            } label: {
                Image(systemName: "square.and.arrow.down")
            }
            .controlSize(.regular)
            .disabled(viewModel.document == nil)
            .help("Save")
            .padding(.trailing, 6)
        }
    }

    private var exportSettingsPopover: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Export Defaults")
                .font(.headline)

            Picker("Format", selection: $settingsFormat) {
                Text("PNG").tag("png")
                Text("JPEG").tag("jpeg")
                Text("HEIC").tag("heic")
            }
            .pickerStyle(.segmented)

            if settingsFormat != "png" {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Quality")
                        Spacer()
                        Text("\(Int(settingsQuality * 100))%")
                            .foregroundStyle(Theme.Colors.secondaryText)
                    }
                    Slider(value: $settingsQuality, in: 0.1...1.0)
                }
            }
        }
        .padding(16)
        .frame(width: 240)
        .onChange(of: settingsFormat) { _, _ in
            saveExportSettings()
        }
        .onChange(of: settingsQuality) { _, _ in
            saveExportSettings()
        }
    }

    private func saveExportSettings() {
        let format = ExportFormat(rawValue: settingsFormat) ?? .png
        ExportPreferences().saveDefaultExportOptions(format: format, quality: CGFloat(settingsQuality))
    }

    @MainActor
    private func quickSave() async {
        guard viewModel.document != nil else { return }

        let options = ExportPreferences().loadDefaultExportOptions()
        do {
            let result = try await viewModel.export(options: options)
            let panel = NSSavePanel()
            panel.allowedContentTypes = [result.format.utType]
            panel.nameFieldStringValue = "PrettyShot-\(UUID().uuidString.prefix(8)).\(result.format.fileExtension)"

            if panel.runModal() == .OK, let url = panel.url {
                try result.data.write(to: url)
                toastMessage = ToastMessage(message: "Saved!")
            }
        } catch {
            toastMessage = ToastMessage(message: "Save failed", icon: "xmark.circle.fill")
        }
    }

    @MainActor
    private func quickCopy() async {
        guard viewModel.document != nil else { return }

        do {
            try await viewModel.copyToClipboard()
            toastMessage = ToastMessage(message: "Copied!")
        } catch {
            toastMessage = ToastMessage(message: "Copy failed", icon: "xmark.circle.fill")
        }
    }

    private func setupKeyboardShortcuts() {
        guard localKeyMonitor == nil else { return }

        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "v" {
                Task { @MainActor in
                    await pasteFromClipboard()
                }
                return nil
            }
            return event
        }
    }

    private func teardownEventObservers() {
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
            self.localKeyMonitor = nil
        }

        for observer in notificationObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        notificationObservers.removeAll()
    }
    #endif

    // MARK: - iOS Layout

    #if os(iOS)
    private var iOSLayout: some View {
        NavigationStack {
            startGalleryView
            .background(Theme.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(isPresented: editorPresentationBinding) {
                iOSEditorLayout
            }
            .sheet(isPresented: $showingExportSheet) {
                ExportSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingExportDefaultsSheet) {
                ExportDefaultsSettingsSheet()
            }
            .alert(item: $editorAlert) { alert in
                switch alert {
                case .photoPermissionDenied:
                    return Alert(
                        title: Text(alert.title),
                        message: Text(alert.message),
                        primaryButton: .default(Text("Open Settings")) {
                            openAppSettings()
                        },
                        secondaryButton: .cancel(Text("Cancel"))
                    )
                case .importFailed:
                    return Alert(
                        title: Text(alert.title),
                        message: Text(alert.message),
                        dismissButton: .default(Text("OK"))
                    )
                }
            }
            .onAppear {
                flowState.showEditorIfNeeded(hasDocument: viewModel.document != nil)
            }
            .onChange(of: viewModel.document?.id) { _, newValue in
                if newValue != nil {
                    flowState.showEditorIfNeeded(hasDocument: true)
                } else {
                    flowState.showGallery()
                }
            }
            .onChange(of: controlMode) { _, newMode in
                if let sanitizedSection = EditorControlState.sanitizedStyleSection(
                    selectedStyleSection,
                    for: newMode
                ) {
                    selectedStyleSection = sanitizedSection
                }
            }
        }
        .confirmationDialog("Discard changes?", isPresented: $flowState.isDiscardConfirmationPresented, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive) {
                discardChangesAndReturnToGallery()
            }
            Button("Cancel", role: .cancel) {
                flowState.cancelDiscardConfirmation()
            }
        } message: {
            Text("If you go back now, your current edits will be lost.")
        }
    }

    private var editorPresentationBinding: Binding<Bool> {
        Binding(
            get: { flowState.isEditorPresented },
            set: { isPresented in
                if !isPresented {
                    flowState.showGallery()
                }
            }
        )
    }

    private var startGalleryView: some View {
        IOSGalleryStartView(
            onSelectImage: { image in
                Task { @MainActor in
                    await viewModel.loadScreenshot(image)
                    flowState.showEditorIfNeeded(hasDocument: viewModel.document != nil)
                }
            },
            onPermissionDenied: {
                editorAlert = .photoPermissionDenied
            },
            onOpenSettings: {
                openAppSettings()
            },
            onPasteFromClipboard: {
                Task { @MainActor in
                    await pasteFromClipboard()
                }
            }
        )
        .navigationTitle("Gallery")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        NotificationCenter.default.post(name: .showFeatureRequests, object: nil)
                    } label: {
                        Image(systemName: "lightbulb")
                    }

                    Menu {
                        Button {
                            showingExportDefaultsSheet = true
                        } label: {
                            Label("Export Defaults", systemImage: "gearshape")
                        }

                        Button {
                            openAppStoreReview()
                        } label: {
                            Label("App bewerten", systemImage: "star")
                        }

                        #if DEBUG
                        Divider()

                        Button {
                            UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
                            NotificationCenter.default.post(name: .resetOnboarding, object: nil)
                        } label: {
                            Label("Onboarding neu starten", systemImage: "arrow.counterclockwise")
                        }
                        #endif
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    private var iOSEditorLayout: some View {
        ScreenshotCanvas(viewModel: viewModel)
            .onDrop(of: [.image], isTargeted: $dropTargeted) { providers in
                handleDrop(providers: providers)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                editorControlDeckInset
            }
            .navigationTitle("PrettyShot")
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        flowState.requestDiscardConfirmation()
                    } label: {
                        Image(systemName: "chevron.backward")
                    }

                    Button {
                        viewModel.undo()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!viewModel.canUndo)
                    .keyboardShortcut("z", modifiers: .command)

                    Button {
                        viewModel.redo()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!viewModel.canRedo)
                    .keyboardShortcut("z", modifiers: [.command, .shift])
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingExportSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(viewModel.document == nil)
                }
            }
    }

    private var editorControlDeckInset: some View {
        EditorControlDeck(
            viewModel: viewModel,
            mode: $controlMode,
            selectedStyleSection: $selectedStyleSection
        )
        .padding(.horizontal, Theme.Dimensions.smallSpacing)
        .padding(.bottom, Theme.Dimensions.smallSpacing)
    }

    @MainActor
    private func openAppStoreReview() {
        // TODO: Replace XXXXXXXXXX with the actual App Store ID once published
        guard let url = URL(string: "https://apps.apple.com/app/idXXXXXXXXXX?action=write-review") else { return }
        UIApplication.shared.open(url)
    }

    @MainActor
    private func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(settingsURL)
    }

    @MainActor
    private func discardChangesAndReturnToGallery() {
        viewModel.clearDocument()
        controlMode = .settings
        selectedStyleSection = EditorControlState.defaultStyleSection
        showingExportSheet = false
        flowState.confirmDiscard()
    }

    private enum EditorAlert: Identifiable {
        case importFailed(String)
        case photoPermissionDenied

        var id: String {
            switch self {
            case .importFailed(let message):
                return "import:\(message)"
            case .photoPermissionDenied:
                return "photo-permission-denied"
            }
        }

        var title: String {
            switch self {
            case .importFailed:
                return "Import Failed"
            case .photoPermissionDenied:
                return "Photo Access Required"
            }
        }

        var message: String {
            switch self {
            case .importFailed(let message):
                return message
            case .photoPermissionDenied:
                return "Allow photo access in Settings to import images from your gallery."
            }
        }
    }
    #endif

    // MARK: - Drop Target

    private var dropTargetOverlay: some View {
        ZStack {
            Color.black.opacity(0.3)

            VStack(spacing: Theme.Dimensions.spacing) {
                Image(systemName: "arrow.down.doc")
                    .font(.system(size: 48))
                    .foregroundStyle(.white)

                Text("Drop screenshot here")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            .padding(Theme.Dimensions.padding * 2)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        }
        .ignoresSafeArea()
    }

    // MARK: - Drop Handling

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
            provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { data, error in
                guard let data = data, error == nil else { return }

                Task { @MainActor in
                    if let image = PlatformImage(data: data) {
                        await viewModel.loadScreenshot(image)
                        #if os(iOS)
                        flowState.showEditorIfNeeded(hasDocument: viewModel.document != nil)
                        #endif
                    }
                }
            }
            return true
        }

        if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier) { item, error in
                guard let data = item as? Data,
                      let url = URL(dataRepresentation: data, relativeTo: nil),
                      error == nil else { return }

                Task { @MainActor in
                    if let imageData = try? Data(contentsOf: url),
                       let image = PlatformImage(data: imageData) {
                        await viewModel.loadScreenshot(image)
                        #if os(iOS)
                        flowState.showEditorIfNeeded(hasDocument: viewModel.document != nil)
                        #endif
                    }
                }
            }
            return true
        }

        return false
    }

    // MARK: - Clipboard

    @MainActor
    private func pasteFromClipboard() async {
        if let image = ImageUtilities.imageFromClipboard() {
            await viewModel.loadScreenshot(image)
            #if os(iOS)
            flowState.showEditorIfNeeded(hasDocument: viewModel.document != nil)
            #endif
        }
    }
}

// MARK: - Notification Names

public extension Notification.Name {
    static let showFeatureRequests = Notification.Name("showFeatureRequests")
    static let resetOnboarding = Notification.Name("resetOnboarding")
}

#Preview {
    EditorScreen()
}
