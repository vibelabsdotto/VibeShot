import SwiftUI
import PrettyShotCore

/// Color picker for annotation colors
public struct AnnotationColorPicker: View {
    @Binding var selectedColor: AnnotationColor
    let colors: [AnnotationColor]
    let showHighlightColors: Bool

    public init(
        selectedColor: Binding<AnnotationColor>,
        colors: [AnnotationColor] = AnnotationColor.presets,
        showHighlightColors: Bool = false
    ) {
        self._selectedColor = selectedColor
        self.colors = showHighlightColors ? AnnotationColor.highlightPresets : colors
        self.showHighlightColors = showHighlightColors
    }

    public var body: some View {
        HStack(spacing: Theme.Dimensions.smallSpacing) {
            ForEach(Array(colors.enumerated()), id: \.offset) { index, color in
                ColorSwatch(
                    color: color,
                    isSelected: selectedColor == color
                ) {
                    withAnimation(Theme.Animations.quick) {
                        selectedColor = color
                    }
                }
            }
        }
    }
}

/// Individual color swatch button
struct ColorSwatch: View {
    let color: AnnotationColor
    let isSelected: Bool
    let action: () -> Void

    private let size: CGFloat = 28

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color.swiftUIColor)
                .frame(width: size, height: size)
                .overlay(
                    Circle()
                        .stroke(Color.white, lineWidth: isSelected ? 2 : 0)
                )
                .overlay(
                    Circle()
                        .stroke(isSelected ? Theme.Colors.accent : Theme.Colors.border, lineWidth: isSelected ? 3 : 1)
                )
        }
        .buttonStyle(.plain)
    }
}

/// Expandable color picker with custom color option
public struct ExpandableColorPicker: View {
    @Binding var selectedColor: AnnotationColor
    @State private var isExpanded = false
    @State private var customColor = Color.red

    public init(selectedColor: Binding<AnnotationColor>) {
        self._selectedColor = selectedColor
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            HStack {
                Text("Color")
                    .font(.subheadline)
                    .foregroundStyle(Theme.Colors.secondaryText)

                Spacer()

                Button {
                    withAnimation(Theme.Animations.standard) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }
            }

            AnnotationColorPicker(selectedColor: $selectedColor)

            if isExpanded {
                HStack {
                    ColorPicker("Custom", selection: $customColor, supportsOpacity: true)
                        .labelsHidden()

                    Button("Apply") {
                        #if os(iOS)
                        let uiColor = UIColor(customColor)
                        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
                        selectedColor = AnnotationColor(red: r, green: g, blue: b, alpha: a)
                        #else
                        let nsColor = NSColor(customColor)
                        let converted = nsColor.usingColorSpace(.deviceRGB) ?? nsColor
                        selectedColor = AnnotationColor(
                            red: converted.redComponent,
                            green: converted.greenComponent,
                            blue: converted.blueComponent,
                            alpha: converted.alphaComponent
                        )
                        #endif
                    }
                    .font(.caption)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        AnnotationColorPicker(selectedColor: .constant(.red))

        AnnotationColorPicker(
            selectedColor: .constant(.highlightYellow),
            showHighlightColors: true
        )

        ExpandableColorPicker(selectedColor: .constant(.blue))
    }
    .padding()
    .frame(width: 300)
}
