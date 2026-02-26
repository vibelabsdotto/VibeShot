import SwiftUI
import PrettyShotCore

struct AspectRatioPicker: View {
    @Binding var selectedAspectRatio: AspectRatio?

    private var availableFormats: [AspectRatio] {
        AspectRatio.mobileEditorPresets
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(availableFormats, id: \.self) { aspectRatio in
                    formatChip(for: aspectRatio)
                }
            }
        }
    }

    @ViewBuilder
    private func formatChip(for aspectRatio: AspectRatio) -> some View {
        let isSelected = currentAspectRatio == aspectRatio

        Button {
            selectedAspectRatio = aspectRatio == .original ? nil : aspectRatio
        } label: {
            Text(label(for: aspectRatio))
                .font(.caption2)
                .fontWeight(.semibold)
                .lineLimit(1)
                .padding(.horizontal, Theme.Dimensions.smallSpacing + 2)
                .padding(.vertical, Theme.Dimensions.tinySpacing + 2)
                .background(
                    isSelected
                        ? Theme.Colors.accent.opacity(0.2)
                        : Theme.Colors.tertiaryBackground
                )
                .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.text)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
        }
        .buttonStyle(.plain)
    }

    private var currentAspectRatio: AspectRatio {
        selectedAspectRatio ?? .original
    }

    private func label(for aspectRatio: AspectRatio) -> String {
        switch aspectRatio {
        case .portrait4x5:
            return "Insta Story"
        case .original:
            return aspectRatio.shortLabel
        default:
            return aspectRatio.shortLabel
        }
    }
}

#Preview {
    AspectRatioPicker(selectedAspectRatio: .constant(nil))
        .padding()
}
