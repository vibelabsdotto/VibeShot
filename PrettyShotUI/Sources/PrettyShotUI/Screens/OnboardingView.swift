import SwiftUI
#if os(iOS)
import Photos
import UIKit
#endif

// MARK: - Permission State

private enum PermissionState {
    case notRequested
    case requesting
    case granted
    case limited
    case denied
}

// MARK: - Onboarding Step Data

private enum OnboardingStep: CaseIterable {
    case welcome
    case style
    case annotate
    case permissions
    case shortcut

    var iconName: String {
        switch self {
        case .welcome:     return "sparkles.rectangle.stack"
        case .style:       return "paintpalette.fill"
        case .annotate:    return "pencil.and.outline"
        case .permissions:
            #if os(iOS)
            return "photo.badge.checkmark"
            #else
            return "rectangle.dashed.badge.record"
            #endif
        case .shortcut:    return "keyboard"
        }
    }

    var headline: String {
        switch self {
        case .welcome:     return "Screenshots, Beautified"
        case .style:       return "Style in Seconds"
        case .annotate:    return "Annotate & Share"
        case .permissions:
            #if os(iOS)
            return "Access Your Photos"
            #else
            return "Enable Screen Capture"
            #endif
        case .shortcut:    return "Capture Your First Screenshot"
        }
    }

    var description: String {
        switch self {
        case .welcome:
            return "Transform plain screenshots into stunning visuals\u{2009}—\u{2009}ready for docs, social media, or presentations."
        case .style:
            return "Choose from 50 gradient backgrounds, device frames, and 24 one-tap style presets."
        case .annotate:
            return "Highlight, redact, blur, add arrows or text\u{2009}—\u{2009}then export as PNG, JPEG, or HEIC."
        case .permissions:
            #if os(iOS)
            return "Allow photo library access so PrettyShot can browse and import your recent screenshots."
            #else
            return "Grant screen recording permission so PrettyShot can capture screenshots directly with a hotkey."
            #endif
        case .shortcut:
            return "Press ⌘⇧2 anytime to capture a screenshot and open it directly in PrettyShot. You can change this shortcut later in Settings."
        }
    }
}

// MARK: - Single Page

private struct OnboardingPageView: View {
    let step: OnboardingStep

    var body: some View {
        VStack(spacing: Theme.Dimensions.spacing * 2) {
            Spacer()

            Image(systemName: step.iconName)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(Theme.Colors.accent)
                .frame(height: 80)

            VStack(spacing: Theme.Dimensions.spacing) {
                Text(step.headline)
                    .font(.title.bold())
                    .foregroundStyle(Theme.Colors.text)
                    .multilineTextAlignment(.center)

                Text(step.description)
                    .font(.body)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, Theme.Dimensions.padding * 2)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Permission Page

private struct OnboardingPermissionPageView: View {
    let step: OnboardingStep
    @Binding var permissionState: PermissionState
    let onRequestPermission: () -> Void

    var body: some View {
        VStack(spacing: Theme.Dimensions.spacing * 2) {
            Spacer()

            Image(systemName: permissionIcon)
                .font(.system(size: 56, weight: .light))
                .foregroundStyle(permissionIconColor)
                .frame(height: 80)
                .contentTransition(.symbolEffect(.replace))

            VStack(spacing: Theme.Dimensions.spacing) {
                Text(step.headline)
                    .font(.title.bold())
                    .foregroundStyle(Theme.Colors.text)
                    .multilineTextAlignment(.center)

                Text(permissionDescription)
                    .font(.body)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.horizontal, Theme.Dimensions.padding * 2)

            if permissionState == .notRequested || permissionState == .requesting {
                Button {
                    onRequestPermission()
                } label: {
                    HStack(spacing: Theme.Dimensions.smallSpacing) {
                        if permissionState == .requesting {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(permissionButtonLabel)
                    }
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: 220)
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(permissionState == .requesting)
            } else if permissionState == .denied {
                Button {
                    openSystemSettings()
                } label: {
                    Text("Open Settings")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: 220)
                }
                .buttonStyle(SecondaryButtonStyle())
            }

            Spacer()
            Spacer()
        }
    }

    private var permissionIcon: String {
        switch permissionState {
        case .granted, .limited:
            return "checkmark.circle.fill"
        case .denied:
            return "exclamationmark.triangle.fill"
        case .notRequested, .requesting:
            return step.iconName
        }
    }

    private var permissionIconColor: Color {
        switch permissionState {
        case .granted, .limited:
            return .green
        case .denied:
            return .orange
        case .notRequested, .requesting:
            return Theme.Colors.accent
        }
    }

    private var permissionDescription: String {
        switch permissionState {
        case .granted:
            #if os(iOS)
            return "Photo library access granted. You're all set!"
            #else
            return "Screen recording permission granted. You're all set!"
            #endif
        case .limited:
            return "Limited photo access granted. You can change this in Settings anytime."
        case .denied:
            #if os(iOS)
            return "Photo access was denied. You can enable it in Settings to browse recent screenshots."
            #else
            return "Screen recording was not enabled. You can grant it later in System Settings\u{2009}›\u{2009}Privacy & Security\u{2009}›\u{2009}Screen Recording."
            #endif
        case .notRequested, .requesting:
            return step.description
        }
    }

    private var permissionButtonLabel: String {
        #if os(iOS)
        return "Allow Photo Access"
        #else
        return "Grant Permission"
        #endif
    }

    private func openSystemSettings() {
        #if os(iOS)
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
        #else
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
        #endif
    }
}

// MARK: - Onboarding View

public struct OnboardingView: View {
    @State private var currentPage = 0
    @State private var permissionState: PermissionState = .notRequested
    #if os(iOS)
    private let steps = OnboardingStep.allCases.filter { $0 != .permissions && $0 != .shortcut }
    #else
    private let steps = OnboardingStep.allCases
    #endif
    private let onComplete: () -> Void

    public init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Page content
            ZStack {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    if index == currentPage {
                        Group {
                            if step == .permissions {
                                OnboardingPermissionPageView(
                                    step: step,
                                    permissionState: $permissionState,
                                    onRequestPermission: requestPermission
                                )
                            } else {
                                OnboardingPageView(step: step)
                            }
                        }
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))
                    }
                }
            }
            .animation(Theme.Animations.standard, value: currentPage)

            // Controls
            VStack(spacing: Theme.Dimensions.spacing * 2) {
                // Page dots
                HStack(spacing: Theme.Dimensions.smallSpacing) {
                    ForEach(0..<steps.count, id: \.self) { index in
                        Circle()
                            .fill(index == currentPage
                                  ? Theme.Colors.accent
                                  : Theme.Colors.secondaryText.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .animation(Theme.Animations.quick, value: currentPage)
                    }
                }

                // Continue / Get Started
                Button {
                    if currentPage < steps.count - 1 {
                        currentPage += 1
                    } else {
                        onComplete()
                    }
                } label: {
                    Text(currentPage < steps.count - 1 ? "Continue" : "Get Started")
                        .font(.headline)
                        .frame(maxWidth: 280)
                }
                .buttonStyle(PrimaryButtonStyle())

                // Skip (only on pages before the last)
                if currentPage < steps.count - 1 {
                    Button("Skip") {
                        onComplete()
                    }
                    .font(.subheadline)
                    .foregroundStyle(Theme.Colors.secondaryText)
                }
            }
            .padding(.bottom, Theme.Dimensions.padding * 2)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .onAppear {
            #if os(macOS)
            checkExistingPermission()
            #endif
        }
    }

    // MARK: - Permission Handling

    private func checkExistingPermission() {
        #if os(iOS)
        let provider = PhotoLibraryRecentsProvider()
        switch provider.authorizationStatus() {
        case .authorized:            permissionState = .granted
        case .limited:               permissionState = .limited
        case .denied, .restricted:   permissionState = .denied
        default: break
        }
        #else
        if CGPreflightScreenCaptureAccess() {
            permissionState = .granted
        }
        #endif
    }

    private func requestPermission() {
        permissionState = .requesting

        Task {
            #if os(iOS)
            let provider = PhotoLibraryRecentsProvider()
            let status = await provider.requestAuthorization()
            await MainActor.run {
                switch status {
                case .authorized:          permissionState = .granted
                case .limited:             permissionState = .limited
                case .denied, .restricted: permissionState = .denied
                default:                   permissionState = .denied
                }
            }
            #else
            let alreadyGranted = CGPreflightScreenCaptureAccess()
            if alreadyGranted {
                await MainActor.run { permissionState = .granted }
            } else {
                CGRequestScreenCaptureAccess()
                // Give user time to interact with System Settings
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                let nowGranted = CGPreflightScreenCaptureAccess()
                await MainActor.run {
                    permissionState = nowGranted ? .granted : .denied
                }
            }
            #endif
        }
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .preferredColorScheme(.dark)
}
