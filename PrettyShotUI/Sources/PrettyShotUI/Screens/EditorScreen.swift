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
    @State private var isSharing = false
    @State private var dropTargeted = false
    @State private var controlMode: EditorControlMode = .settings
    @State private var selectedStyleSection: EditorStyleSection = EditorControlState.defaultStyleSection

    #if os(iOS)
    @State private var showGalleryStart = true
    @State private var showingGallerySheet = false
    @State private var editorAlert: EditorAlert?
    #endif

    #if os(macOS)
    @State private var localKeyMonitor: Any?
    @State private var notificationObservers: [NSObjectProtocol] = []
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
            macOSToolbar

            Divider()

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
        .sheet(isPresented: $showingExportSheet) {
            ExportSheet(viewModel: viewModel)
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

        notificationObservers = [loadObserver, exportObserver]
    }

    private var macOSToolbar: some View {
        ViewThatFits(in: .horizontal) {
            WrappingToolbarLayout(
                horizontalSpacing: Theme.Dimensions.spacing,
                verticalSpacing: Theme.Dimensions.smallSpacing
            ) {
                macOSUndoRedoGroup
                macOSExportGroup
            }

            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: Theme.Dimensions.spacing) {
                    macOSUndoRedoGroup
                    macOSExportGroup
                }
                .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal, Theme.Dimensions.padding)
        .padding(.vertical, Theme.Dimensions.smallPadding)
        .background(Theme.Colors.secondaryBackground)
    }

    private var macOSUndoRedoGroup: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            Button {
                viewModel.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
            }
            .disabled(!viewModel.canUndo)
            .keyboardShortcut("z", modifiers: .command)
            .help("Undo")

            Button {
                viewModel.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
            }
            .disabled(!viewModel.canRedo)
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .help("Redo")
        }
    }

    private var macOSExportGroup: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            Button {
                showingExportSheet = true
            } label: {
                Label("Export", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(viewModel.document == nil)
            .keyboardShortcut("e", modifiers: .command)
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
            Group {
                if shouldShowGalleryStart {
                    startGalleryView
                } else {
                    iOSEditorLayout
                }
            }
            .background(Theme.Colors.background)
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingExportSheet) {
                ExportSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showingExportDefaultsSheet) {
                ExportDefaultsSettingsSheet()
            }
            .sheet(isPresented: $showingGallerySheet) {
                NavigationStack {
                    IOSGalleryStartView(
                        onSelectImage: { image in
                            Task { @MainActor in
                                await viewModel.loadScreenshot(image)
                                showGalleryStart = false
                                showingGallerySheet = false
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
                                if viewModel.document != nil {
                                    showGalleryStart = false
                                    showingGallerySheet = false
                                }
                            }
                        }
                    )
                    .navigationTitle("Gallery")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                showingGallerySheet = false
                            }
                        }
                    }
                }
                .preferredColorScheme(.dark)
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
                case .importFailed, .shareFailed:
                    return Alert(
                        title: Text(alert.title),
                        message: Text(alert.message),
                        dismissButton: .default(Text("OK"))
                    )
                }
            }
            .onAppear {
                if viewModel.document != nil {
                    showGalleryStart = false
                }
            }
            .onChange(of: viewModel.document?.id) { _, newValue in
                if newValue != nil {
                    showGalleryStart = false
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
    }

    private var shouldShowGalleryStart: Bool {
        showGalleryStart && viewModel.document == nil
    }

    private var startGalleryView: some View {
        IOSGalleryStartView(
            onSelectImage: { image in
                Task { @MainActor in
                    await viewModel.loadScreenshot(image)
                    showGalleryStart = false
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
                    if viewModel.document != nil {
                        showGalleryStart = false
                    }
                }
            }
        )
        .navigationTitle("Gallery")
    }

    private var iOSEditorLayout: some View {
        ZStack(alignment: .bottom) {
            ScreenshotCanvas(viewModel: viewModel)
                .onDrop(of: [.image], isTargeted: $dropTargeted) { providers in
                    handleDrop(providers: providers)
                }

            EditorControlDeck(
                viewModel: viewModel,
                mode: $controlMode,
                selectedStyleSection: $selectedStyleSection
            )
            .padding(.horizontal, Theme.Dimensions.smallSpacing)
            .padding(.bottom, Theme.Dimensions.smallSpacing)
        }
        .navigationTitle("PrettyShot")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                HStack {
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
            }

            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: Theme.Dimensions.smallSpacing) {
                    Button {
                        showingGallerySheet = true
                    } label: {
                        Image(systemName: "photo.on.rectangle.angled")
                    }

                    Button {
                        showingExportDefaultsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }

                    Button {
                        Task { @MainActor in
                            await shareDocument()
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up.on.square")
                    }
                    .disabled(viewModel.document == nil || isSharing)
                    .keyboardShortcut("s", modifiers: [.command, .shift])

                    Button {
                        showingExportSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .disabled(viewModel.document == nil)
                    .keyboardShortcut("e", modifiers: .command)
                }
            }
        }
    }

    @MainActor
    private func openAppSettings() {
        guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(settingsURL)
    }

    @MainActor
    private func shareDocument() async {
        guard viewModel.document != nil else { return }

        isSharing = true
        defer { isSharing = false }

        do {
            let exportOptions = ExportPreferences().loadDefaultExportOptions()
            let url = try await viewModel.createShareFile(options: exportOptions)
            try presentShareSheet(with: url)
        } catch {
            editorAlert = .shareFailed(error.localizedDescription)
        }
    }

    @MainActor
    private func presentShareSheet(with url: URL) throws {
        guard let presenter = activePresenterViewController() else {
            throw SharePresentationError.presenterUnavailable
        }

        let activityVC = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )

        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.midY,
                width: 0,
                height: 0
            )
            popover.permittedArrowDirections = []
        }

        presenter.present(activityVC, animated: true)
    }

    @MainActor
    private func activePresenterViewController() -> UIViewController? {
        guard
            let windowScene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
            let rootViewController = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else {
            return nil
        }

        var presenter = rootViewController
        while let presentedViewController = presenter.presentedViewController {
            presenter = presentedViewController
        }
        return presenter
    }

    private enum SharePresentationError: LocalizedError {
        case presenterUnavailable

        var errorDescription: String? {
            switch self {
            case .presenterUnavailable:
                return "Unable to present the iOS share sheet."
            }
        }
    }

    private enum EditorAlert: Identifiable {
        case shareFailed(String)
        case importFailed(String)
        case photoPermissionDenied

        var id: String {
            switch self {
            case .shareFailed(let message):
                return "share:\(message)"
            case .importFailed(let message):
                return "import:\(message)"
            case .photoPermissionDenied:
                return "photo-permission-denied"
            }
        }

        var title: String {
            switch self {
            case .shareFailed:
                return "Share Failed"
            case .importFailed:
                return "Import Failed"
            case .photoPermissionDenied:
                return "Photo Access Required"
            }
        }

        var message: String {
            switch self {
            case .shareFailed(let message):
                return message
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
                        showGalleryStart = false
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
                        showGalleryStart = false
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
            showGalleryStart = false
            #endif
        }
    }
}

#Preview {
    EditorScreen()
}
