import SwiftUI
import AppKit
@preconcurrency import KeyboardShortcuts
import VibeShotUI
import VibeShotCore
import FeaturamaSdk
import Sparkle

private enum AppConstants {
    static let editorWindowID = "editor-window"
}

@MainActor
final class EditorWindowRouter {
    static let shared = EditorWindowRouter()

    private weak var trackedWindow: NSWindow?
    private var openEditorWindowAction: (() -> Void)?

    private init() {}

    func registerOpenEditorWindowAction(_ action: @escaping () -> Void) {
        openEditorWindowAction = action
    }

    func registerEditorWindow(_ window: NSWindow?) {
        guard let window else { return }
        window.identifier = NSUserInterfaceItemIdentifier(AppConstants.editorWindowID)
        trackedWindow = window
    }

    func focusOrOpenEditorWindow() {
        NSApp.activate(ignoringOtherApps: true)

        if let trackedWindow, trackedWindow.isVisible {
            trackedWindow.makeKeyAndOrderFront(nil)
            return
        }

        if let existingWindow = existingEditorWindow() {
            trackedWindow = existingWindow
            existingWindow.makeKeyAndOrderFront(nil)
            return
        }

        openEditorWindowAction?()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self, let openedWindow = self.existingEditorWindow() else { return }
            self.trackedWindow = openedWindow
            openedWindow.makeKeyAndOrderFront(nil)
        }
    }

    private func existingEditorWindow() -> NSWindow? {
        NSApp.windows.first { $0.identifier?.rawValue == AppConstants.editorWindowID }
    }
}

private struct EditorWindowAccessor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            EditorWindowRouter.shared.registerEditorWindow(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            EditorWindowRouter.shared.registerEditorWindow(nsView.window)
        }
    }
}

private struct EditorWindowRootView: View {
    @Environment(\.openWindow) private var openWindow
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("showWelcomeOnLaunch") private var showWelcomeOnLaunch = true
    @State private var showOnboarding = false
    @State private var showingFeatureRequests = false

    var body: some View {
        EditorScreen()
            .frame(minWidth: 900, minHeight: 600)
            .onDrop(of: [.image, .fileURL], isTargeted: nil) { providers in
                handleDrop(providers)
            }
            .background(EditorWindowAccessor())
            .onAppear {
                EditorWindowRouter.shared.registerOpenEditorWindowAction {
                    openWindow(id: AppConstants.editorWindowID)
                }
                if !hasCompletedOnboarding || showWelcomeOnLaunch {
                    showOnboarding = true
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .showFeatureRequests)) { _ in
                showingFeatureRequests = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .resetOnboarding)) { _ in
                hasCompletedOnboarding = false
                showOnboarding = true
            }
            .sheet(isPresented: $showingFeatureRequests) {
                FeaturamaView(
                    accentColor: .accentColor,
                    colorScheme: .dark,
                    theme: FeaturamaThemeOverrides(
                        background: Color(red: 0.098, green: 0.098, blue: 0.098),
                        card: Color(red: 0.125, green: 0.125, blue: 0.125),
                        secondary: Color(red: 0.165, green: 0.165, blue: 0.165),
                        accentForeground: .white,
                        border: Color(red: 0.149, green: 0.149, blue: 0.149),
                        gray100: Color(red: 0.165, green: 0.165, blue: 0.165)
                    )
                )
                .frame(width: 500, height: 550)
                .preferredColorScheme(.dark)
            }
            .sheet(isPresented: $showOnboarding) {
                OnboardingView {
                    hasCompletedOnboarding = true
                    showWelcomeOnLaunch = false
                    showOnboarding = false
                }
                .frame(width: 500, height: 520)
                .preferredColorScheme(.dark)
            }
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first else { return false }

        if provider.hasItemConformingToTypeIdentifier("public.image") {
            provider.loadDataRepresentation(forTypeIdentifier: "public.image") { data, _ in
                guard let data = data, let image = NSImage(data: data) else { return }
                Task { @MainActor in
                    EditorWindowRouter.shared.focusOrOpenEditorWindow()
                    NotificationCenter.default.post(name: .loadImage, object: image)
                }
            }
            return true
        }

        return false
    }
}

@main
struct VibeShotMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    private let updaterController = SPUStandardUpdaterController(
        startingUpdater: true,
        updaterDelegate: nil,
        userDriverDelegate: nil
    )

    var body: some Scene {
        WindowGroup(id: AppConstants.editorWindowID) {
            EditorWindowRootView()
                .preferredColorScheme(.dark)
                .tint(.accentColor)
        }
        .windowToolbarStyle(.unified(showsTitle: false))
        .commands {
            CommandGroup(after: .appInfo) {
                CheckForUpdatesView(updater: updaterController.updater)
            }

            CommandGroup(replacing: .undoRedo) {
                Button("Undo") {
                    NotificationCenter.default.post(name: .undoInEditor, object: nil)
                }
                .keyboardShortcut("z", modifiers: .command)

                Button("Redo") {
                    NotificationCenter.default.post(name: .redoInEditor, object: nil)
                }
                .keyboardShortcut("y", modifiers: .command)
            }

            CommandGroup(replacing: .newItem) {
                Button("Open Image...") {
                    openImagePanel()
                }
                .keyboardShortcut("o", modifiers: .command)

                Button("Paste from Clipboard") {
                    pasteFromClipboard()
                }
                .keyboardShortcut("v", modifiers: .command)
            }

            CommandGroup(after: .newItem) {
                Divider()

                Button("Save") {
                    NotificationCenter.default.post(name: .quickSave, object: nil)
                }
                .keyboardShortcut("s", modifiers: .command)

                Button("Copy to Clipboard") {
                    NotificationCenter.default.post(name: .quickCopy, object: nil)
                }
                .keyboardShortcut("c", modifiers: .command)

                Divider()

                Button("Export...") {
                    NotificationCenter.default.post(name: .showExportSheet, object: nil)
                }
                .keyboardShortcut("e", modifiers: .command)
            }

            #if DEBUG
            CommandGroup(after: .help) {
                Divider()

                Button("Reset Onboarding") {
                    NotificationCenter.default.post(name: .resetOnboarding, object: nil)
                }
            }
            #endif
        }

        Settings {
            SettingsView(updater: updaterController.updater)
                .preferredColorScheme(.dark)
                .tint(.accentColor)
        }
    }

    private func openImagePanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image, .png, .jpeg, .heic, .tiff]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        Task {
            guard let image = try? await IncomingImageLoader.load(from: url) else { return }
            await MainActor.run {
                EditorWindowRouter.shared.focusOrOpenEditorWindow()
                NotificationCenter.default.post(name: .loadImage, object: image)
            }
        }
    }

    private func pasteFromClipboard() {
        guard let image = ImageUtilities.imageFromClipboard() else { return }
        EditorWindowRouter.shared.focusOrOpenEditorWindow()
        NotificationCenter.default.post(name: .loadImage, object: image)
    }
}

// MARK: - App Delegate

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var defaultsObserver: NSObjectProtocol?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        try? FeaturamaSdk.configure(apiKey: "fm_live_6u9wnDAADjqbWAsxQL32rXah")
        setupStatusItem()
        registerScreenshotHotkey()
        applyGlobalHotkeySetting()
        observeSettingsChanges()
    }

    func applicationWillTerminate(_ notification: Notification) {
        KeyboardShortcuts.disable(.captureScreenshot)
        if let defaultsObserver {
            NotificationCenter.default.removeObserver(defaultsObserver)
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            EditorWindowRouter.shared.focusOrOpenEditorWindow()
        }
        return true
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        guard let button = statusItem?.button else { return }
        button.image = NSImage(
            systemSymbolName: "camera.viewfinder",
            accessibilityDescription: "VibeShot"
        )
        button.image?.isTemplate = true
        button.action = #selector(statusItemClicked)
        button.target = self
    }

    @objc private func statusItemClicked() {
        EditorWindowRouter.shared.focusOrOpenEditorWindow()
    }

    private func registerScreenshotHotkey() {
        KeyboardShortcuts.onKeyUp(for: .captureScreenshot) {
            Task { @MainActor in
                await ScreenshotCaptureService.shared.captureInteractiveScreenshotAndLoad()
            }
        }
    }

    private func applyGlobalHotkeySetting() {
        let isEnabled = (UserDefaults.standard.object(forKey: "globalHotkeyEnabled") as? Bool) ?? true

        if isEnabled {
            KeyboardShortcuts.enable(.captureScreenshot)
        } else {
            KeyboardShortcuts.disable(.captureScreenshot)
        }
    }

    private func observeSettingsChanges() {
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.applyGlobalHotkeySetting()
            }
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let loadImage = Notification.Name("loadImage")
    static let showExportSheet = Notification.Name("showExportSheet")
    static let undoInEditor = Notification.Name("undoInEditor")
    static let redoInEditor = Notification.Name("redoInEditor")
    static let quickSave = Notification.Name("quickSave")
    static let quickCopy = Notification.Name("quickCopy")
}

// MARK: - Keyboard Shortcuts

extension KeyboardShortcuts.Name {
    @MainActor static let captureScreenshot = Self(
        "captureScreenshot",
        default: .init(.two, modifiers: [.command, .shift])
    )
}

// MARK: - Check for Updates

@MainActor
final class CheckForUpdatesViewModel: ObservableObject {
    @Published var canCheckForUpdates = false
    private let updater: SPUUpdater

    init(updater: SPUUpdater) {
        self.updater = updater
        updater.publisher(for: \.canCheckForUpdates)
            .assign(to: &$canCheckForUpdates)
    }

    func checkForUpdates() {
        updater.checkForUpdates()
    }
}

struct CheckForUpdatesView: View {
    @ObservedObject private var viewModel: CheckForUpdatesViewModel

    init(updater: SPUUpdater) {
        self.viewModel = CheckForUpdatesViewModel(updater: updater)
    }

    var body: some View {
        Button("Check for Updates…", action: viewModel.checkForUpdates)
            .disabled(!viewModel.canCheckForUpdates)
    }
}

// MARK: - Settings View

struct SettingsView: View {
    let updater: SPUUpdater

    @AppStorage(ExportPreferences.defaultExportFormatKey) private var defaultExportFormat = "png"
    @AppStorage(ExportPreferences.defaultExportQualityKey) private var defaultExportQuality = 1.0
    @AppStorage("showWelcomeOnLaunch") private var showWelcomeOnLaunch = true
    @AppStorage("globalHotkeyEnabled") private var globalHotkeyEnabled = true

    var body: some View {
        TabView {
            GeneralSettingsView(
                updater: updater,
                showWelcomeOnLaunch: $showWelcomeOnLaunch,
                globalHotkeyEnabled: $globalHotkeyEnabled
            )
            .tabItem {
                Label("General", systemImage: "gear")
            }

            ExportSettingsView(
                defaultExportFormat: $defaultExportFormat,
                defaultExportQuality: $defaultExportQuality
            )
            .tabItem {
                Label("Export", systemImage: "square.and.arrow.up")
            }

            FeaturamaView(
                accentColor: .accentColor,
                colorScheme: .dark,
                theme: FeaturamaThemeOverrides(
                    background: Color(red: 0.098, green: 0.098, blue: 0.098),
                    card: Color(red: 0.125, green: 0.125, blue: 0.125),
                    secondary: Color(red: 0.165, green: 0.165, blue: 0.165),
                    accentForeground: .white,
                    border: Color(red: 0.149, green: 0.149, blue: 0.149),
                    gray100: Color(red: 0.165, green: 0.165, blue: 0.165)
                )
            )
            .tabItem {
                Label("Feature Requests", systemImage: "lightbulb")
            }
        }
        .frame(width: 500, height: 550)
        .background(Theme.Colors.background.ignoresSafeArea())
        .tint(.accentColor)
    }
}

struct GeneralSettingsView: View {
    let updater: SPUUpdater
    @Binding var showWelcomeOnLaunch: Bool
    @Binding var globalHotkeyEnabled: Bool

    var body: some View {
        Form {
            Toggle("Show welcome screen on launch", isOn: $showWelcomeOnLaunch)

            Toggle("Automatically check for updates", isOn: Binding(
                get: { updater.automaticallyChecksForUpdates },
                set: { updater.automaticallyChecksForUpdates = $0 }
            ))

            Toggle("Enable global hotkeys", isOn: $globalHotkeyEnabled)

            Section("Screenshot Hotkey") {
                KeyboardShortcuts.Recorder("Shortcut:", name: .captureScreenshot)
                    .disabled(!globalHotkeyEnabled)

                Text("Default is ⌘⇧2. Triggering it opens interactive capture and loads the result into VibeShot.")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.background)
        .tint(.accentColor)
        .padding(Theme.Dimensions.smallPadding)
    }
}

struct ExportSettingsView: View {
    @Binding var defaultExportFormat: String
    @Binding var defaultExportQuality: Double

    var body: some View {
        Form {
            Picker("Default Format", selection: $defaultExportFormat) {
                Text("PNG").tag("png")
                Text("JPEG").tag("jpeg")
                Text("HEIC").tag("heic")
            }

            if defaultExportFormat != "png" {
                VStack(alignment: .leading) {
                    Text("Default Quality: \(Int(defaultExportQuality * 100))%")
                        .foregroundStyle(Theme.Colors.secondaryText)
                    Slider(value: $defaultExportQuality, in: 0.1...1.0)
                }
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(Theme.Colors.background)
        .tint(.accentColor)
        .padding(Theme.Dimensions.smallPadding)
    }
}
