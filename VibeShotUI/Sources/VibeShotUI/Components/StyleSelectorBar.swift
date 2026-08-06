import SwiftUI

struct StyleSelectorBar: View {
    @Binding var selectedSection: EditorStyleSection

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(EditorStyleSection.allCases, id: \.self) { section in
                    selectorChip(for: section)
                }
            }
            .padding(.horizontal, Theme.Dimensions.smallPadding)
            .padding(.vertical, Theme.Dimensions.smallSpacing)
        }
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func selectorChip(for section: EditorStyleSection) -> some View {
        let isSelected = section == selectedSection

        Button {
            withAnimation(Theme.Animations.quick) {
                selectedSection = section
            }
        } label: {
            HStack(spacing: Theme.Dimensions.tinySpacing) {
                Image(systemName: section.iconName)
                    .font(.system(size: 13, weight: .semibold))
                Text(section.title)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .lineLimit(1)
            }
            .padding(.horizontal, Theme.Dimensions.smallSpacing + 2)
            .padding(.vertical, Theme.Dimensions.tinySpacing + 2)
            .background(
                RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                    .fill(isSelected ? Theme.Colors.accent.opacity(0.2) : Theme.Colors.tertiaryBackground)
            )
            .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.text)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    StyleSelectorBar(selectedSection: .constant(.background))
        .padding()
}
