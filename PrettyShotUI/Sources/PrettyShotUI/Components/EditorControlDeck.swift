import SwiftUI
import PrettyShotCore

struct EditorControlDeck: View {
    @Bindable var viewModel: EditorViewModel
    @Binding var mode: EditorControlMode
    @Binding var selectedStyleSection: EditorStyleSection

    var body: some View {
        VStack(spacing: Theme.Dimensions.smallSpacing) {
            firstBar
            secondBar
            EditorModeSwitchBar(mode: $mode)
        }
        .padding(.horizontal, Theme.Dimensions.smallSpacing)
        .padding(.vertical, Theme.Dimensions.smallSpacing)
        .background(Theme.Colors.tabBarBackground.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border, lineWidth: 1)
        )
        .shadow(color: Theme.Colors.shadow, radius: 8, y: 2)
    }

    @ViewBuilder
    private var firstBar: some View {
        switch mode {
        case .settings:
            StyleSelectorBar(selectedSection: $selectedStyleSection)
        case .annotate:
            ScrollView(.horizontal, showsIndicators: false) {
                ToolPicker(selectedTool: $viewModel.selectedTool)
                    .padding(.horizontal, 1)
            }
            .background(Theme.Colors.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                    .stroke(Theme.Colors.border, lineWidth: 1)
            )
        }
    }

    @ViewBuilder
    private var secondBar: some View {
        switch mode {
        case .settings:
            StyleDetailBar(viewModel: viewModel, selectedSection: selectedStyleSection)
        case .annotate:
            AnnotationDetailBar(viewModel: viewModel)
        }
    }
}

#Preview {
    EditorControlDeck(
        viewModel: EditorViewModel(),
        mode: .constant(.settings),
        selectedStyleSection: .constant(.background)
    )
}
