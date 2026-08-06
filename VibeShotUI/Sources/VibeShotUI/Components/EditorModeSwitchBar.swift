import SwiftUI

struct EditorModeSwitchBar: View {
    @Binding var mode: EditorControlMode

    var body: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            ForEach(EditorControlMode.allCases, id: \.self) { candidate in
                modeButton(for: candidate)
            }
        }
        .padding(.horizontal, Theme.Dimensions.smallPadding)
        .padding(.vertical, Theme.Dimensions.smallSpacing)
        .background(Theme.Colors.tabBarBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func modeButton(for candidate: EditorControlMode) -> some View {
        let isActive = candidate == mode

        Button {
            withAnimation(Theme.Animations.standard) {
                mode = candidate
            }
        } label: {
            HStack(spacing: Theme.Dimensions.tinySpacing) {
                Image(systemName: candidate.iconName)
                    .font(.system(size: 14, weight: .semibold))
                Text(candidate.title)
                    .font(.caption)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Dimensions.tinySpacing + 2)
            .background(
                RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius)
                    .fill(isActive ? Theme.Colors.accent : Color.clear)
            )
            .foregroundStyle(isActive ? Theme.Colors.accentForeground : Theme.Colors.tabBarInactive)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    EditorModeSwitchBar(mode: .constant(.settings))
        .padding()
}
