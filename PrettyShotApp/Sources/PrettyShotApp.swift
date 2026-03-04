import SwiftUI
import PrettyShotUI
import PrettyShotCore
import FeaturamaSdk

@main
struct PrettyShotApp: App {
    @State private var viewModel = EditorViewModel()
    @State private var showingFeatureRequests = false
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    private let appGroupID = "group.com.prettyshot.shared"
    private let appGroupLoadRetryCount = 3
    private let appGroupLoadRetryDelayNanoseconds: UInt64 = 150_000_000

    init() {
        try? FeaturamaSdk.configure(apiKey: "fm_live_6u9wnDAADjqbWAsxQL32rXah")
    }

    var body: some Scene {
        WindowGroup {
            EditorScreen(viewModel: viewModel)
                .preferredColorScheme(.dark)
                .onReceive(NotificationCenter.default.publisher(for: .showFeatureRequests)) { _ in
                    showingFeatureRequests = true
                }
                .onReceive(NotificationCenter.default.publisher(for: .resetOnboarding)) { _ in
                    hasCompletedOnboarding = false
                }
                .sheet(isPresented: $showingFeatureRequests) {
                    FeaturamaView(
                        accentColor: .accentColor,
                        colorScheme: .dark,
                        theme: FeaturamaThemeOverrides(
                            background: Color(red: 0.098, green: 0.098, blue: 0.098),       // #191919
                            card: Color(red: 0.125, green: 0.125, blue: 0.125),              // #202020
                            secondary: Color(red: 0.165, green: 0.165, blue: 0.165),         // #2a2a2a
                            accentForeground: .white,
                            border: Color(red: 0.149, green: 0.149, blue: 0.149),            // #262626
                            gray100: Color(red: 0.165, green: 0.165, blue: 0.165)            // #2a2a2a
                        )
                    )
                    .preferredColorScheme(.dark)
                }
                .fullScreenCover(isPresented: Binding(
                    get: { !hasCompletedOnboarding },
                    set: { if !$0 { hasCompletedOnboarding = true } }
                )) {
                    OnboardingView {
                        hasCompletedOnboarding = true
                    }
                    .preferredColorScheme(.dark)
                }
                .onOpenURL { url in
                    Task { @MainActor in
                        await handleOpenURL(url)
                    }
                }
        }
    }

    @MainActor
    private func handleOpenURL(_ url: URL) async {
        switch IncomingImageSourceParser.parse(url) {
        case .appGroupFile(let name):
            guard let containerURL = FileManager.default.containerURL(
                forSecurityApplicationGroupIdentifier: appGroupID
            ) else {
                print("Failed to access app group container: \(appGroupID)")
                return
            }
            await loadImageFromAppGroupFile(
                named: name,
                in: containerURL
            )

        case .localFile(let fileURL):
            _ = await loadImage(from: fileURL)

        case .unsupported:
            _ = await loadImage(from: url)
        }
    }

    @MainActor
    private func loadImageFromAppGroupFile(named name: String, in containerURL: URL) async {
        let fileURL = containerURL.appendingPathComponent(name)

        for attempt in 1...appGroupLoadRetryCount {
            let isFinalAttempt = attempt == appGroupLoadRetryCount
            if await loadImage(from: fileURL, logErrors: isFinalAttempt) {
                removeSharedFileIfNeeded(at: fileURL)
                return
            }

            guard !isFinalAttempt else { break }
            try? await Task.sleep(nanoseconds: appGroupLoadRetryDelayNanoseconds)
        }

        print("Failed to load shared app-group image after \(appGroupLoadRetryCount) attempts: \(fileURL.lastPathComponent)")
    }

    @MainActor
    private func loadImage(from url: URL, logErrors: Bool = true) async -> Bool {
        do {
            let data = try Data(contentsOf: url)
            guard let image = PlatformImage(data: data) else {
                if logErrors {
                    print("Failed to decode image data from URL: \(url)")
                }
                return false
            }
            await viewModel.loadScreenshot(image)
            return true
        } catch {
            if logErrors {
                print("Failed to load image from URL \(url): \(error)")
            }
            return false
        }
    }

    private func removeSharedFileIfNeeded(at url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            print("Failed to remove shared app-group file \(url.lastPathComponent): \(error)")
        }
    }
}
