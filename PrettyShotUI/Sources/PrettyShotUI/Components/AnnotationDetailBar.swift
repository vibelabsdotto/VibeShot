import SwiftUI
import PrettyShotCore

struct AnnotationDetailBar: View {
    @Bindable var viewModel: EditorViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            HStack {
                Text("Annotation")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)

                Spacer()

                if viewModel.selectedTool != nil {
                    Button("Clear Tool") {
                        withAnimation(Theme.Animations.quick) {
                            viewModel.selectedTool = nil
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.accent)
                }
            }

            AnnotationColorPicker(
                selectedColor: $viewModel.selectedColor,
                showHighlightColors: viewModel.selectedTool == .highlight
            )

            StrokeWidthControl(
                strokeWidth: Binding(
                    get: { viewModel.annotationProperties.strokeWidth },
                    set: { viewModel.updateStrokeWidth($0) }
                ),
                compact: true
            )
        }
        .padding(Theme.Dimensions.smallPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.Colors.secondaryBackground)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Dimensions.panelCornerRadius)
                .stroke(Theme.Colors.border, lineWidth: 1)
        )
    }
}

#Preview {
    AnnotationDetailBar(viewModel: EditorViewModel())
        .padding()
}
