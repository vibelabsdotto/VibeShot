import SwiftUI

// MARK: - Onboarding Step Data

private enum OnboardingStep: CaseIterable {
    case welcome
    case style
    case annotate

    var iconName: String {
        switch self {
        case .welcome:  return "sparkles.rectangle.stack"
        case .style:    return "paintpalette.fill"
        case .annotate: return "pencil.and.outline"
        }
    }

    var headline: String {
        switch self {
        case .welcome:  return "Screenshots, Beautified"
        case .style:    return "Style in Seconds"
        case .annotate: return "Annotate & Share"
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
    }
}

// MARK: - Onboarding View

public struct OnboardingView: View {
    @State private var currentPage = 0
    private let steps = OnboardingStep.allCases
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
                        OnboardingPageView(step: step)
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
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .preferredColorScheme(.dark)
}
