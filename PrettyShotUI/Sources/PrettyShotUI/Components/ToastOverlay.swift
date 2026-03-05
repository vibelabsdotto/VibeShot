import SwiftUI

/// A brief toast message shown as an overlay.
public struct ToastMessage: Equatable, Identifiable {
    public let id = UUID()
    public let message: String
    public let icon: String

    public init(message: String, icon: String = "checkmark.circle.fill") {
        self.message = message
        self.icon = icon
    }
}

/// Overlay that displays a toast capsule at the top of its parent view.
public struct ToastOverlay: View {
    @Binding var toast: ToastMessage?

    @State private var isVisible = false

    public init(toast: Binding<ToastMessage?>) {
        _toast = toast
    }

    public var body: some View {
        ZStack(alignment: .top) {
            Color.clear

            if let toast, isVisible {
                HStack(spacing: 8) {
                    Image(systemName: toast.icon)
                        .foregroundStyle(.green)
                    Text(toast.message)
                        .font(.system(.body, weight: .medium))
                        .foregroundStyle(Theme.Colors.text)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                .transition(.move(edge: .top).combined(with: .opacity))
                .padding(.top, 12)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: toast) { _, newValue in
            guard newValue != nil else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                isVisible = true
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(.easeOut(duration: 0.25)) {
                    isVisible = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    toast = nil
                }
            }
        }
    }
}
