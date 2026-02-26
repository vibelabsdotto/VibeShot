import SwiftUI
import PrettyShotCore

/// Picker for selecting background styles
public struct BackgroundPicker: View {
    @Binding var selectedBackground: CanvasBackground
    @State private var selectedCategory: BackgroundCategory = .solid

    public init(selectedBackground: Binding<CanvasBackground>) {
        self._selectedBackground = selectedBackground
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.spacing) {
            // Category tabs
            HStack(spacing: Theme.Dimensions.smallSpacing) {
                ForEach(BackgroundCategory.allCases, id: \.self) { category in
                    CategoryTab(
                        title: category.displayName,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(Theme.Animations.quick) {
                            selectedCategory = category
                        }
                    }
                }
            }

            // Background options grid
            LazyVGrid(columns: gridColumns, spacing: Theme.Dimensions.smallSpacing) {
                ForEach(backgroundsForCategory, id: \.self) { background in
                    BackgroundTile(
                        background: background,
                        isSelected: selectedBackground == background
                    ) {
                        withAnimation(Theme.Animations.quick) {
                            selectedBackground = background
                        }
                    }
                }
            }
        }
    }

    private var gridColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 60, maximum: 80), spacing: Theme.Dimensions.smallSpacing)]
    }

    private var backgroundsForCategory: [CanvasBackground] {
        switch selectedCategory {
        case .solid:
            return solidColors
        case .gradient:
            return gradients
        }
    }

    private var solidColors: [CanvasBackground] {
        [
            .solidColor(.white),
            .solidColor(.black),
            .solidColor(AnnotationColor(red: 0.95, green: 0.95, blue: 0.97)),
            .solidColor(AnnotationColor(red: 0.2, green: 0.2, blue: 0.25)),
            .solidColor(AnnotationColor(red: 0.0, green: 0.48, blue: 1.0)),
            .solidColor(AnnotationColor(red: 0.2, green: 0.78, blue: 0.35)),
            .solidColor(AnnotationColor(red: 1.0, green: 0.58, blue: 0.0)),
            .solidColor(AnnotationColor(red: 0.69, green: 0.32, blue: 0.87)),
            .transparent
        ]
    }

    private var gradients: [CanvasBackground] {
        GradientStyle.presets.map { .gradient($0) }
    }
}

// MARK: - Background Category

enum BackgroundCategory: String, CaseIterable {
    case solid
    case gradient

    var displayName: String {
        switch self {
        case .solid: return "Solid"
        case .gradient: return "Gradient"
        }
    }
}

// MARK: - Category Tab

struct CategoryTab: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundStyle(isSelected ? Theme.Colors.accent : Theme.Colors.secondaryText)
                .padding(.horizontal, Theme.Dimensions.smallPadding)
                .padding(.vertical, Theme.Dimensions.tinySpacing)
                .background(
                    isSelected
                        ? Theme.Colors.accent.opacity(0.1)
                        : Color.clear
                )
                .clipShape(RoundedRectangle(cornerRadius: Theme.Dimensions.buttonCornerRadius))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Background Tile

struct BackgroundTile: View {
    let background: CanvasBackground
    let isSelected: Bool
    let action: () -> Void

    private let tileSize: CGFloat = 60

    var body: some View {
        Button(action: action) {
            ZStack {
                // Background preview
                backgroundPreview
                    .frame(width: tileSize, height: tileSize)
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                // Selection indicator
                if isSelected {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Theme.Colors.accent, lineWidth: 3)

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.white, Theme.Colors.accent)
                }
            }
            .frame(width: tileSize, height: tileSize)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var backgroundPreview: some View {
        switch background {
        case .solidColor(let color):
            if color.alpha < 1 {
                // Show checkerboard for transparency
                TransparencyPattern()
                    .overlay(Rectangle().fill(color.swiftUIColor))
            } else {
                Rectangle().fill(color.swiftUIColor)
            }

        case .gradient(let gradient):
            gradientPreview(gradient)

        case .wallpaper(let type):
            gradientPreview(type.legacyFallbackGradient)

        case .transparent:
            TransparencyPattern()
        }
    }

    private func gradientPreview(_ gradient: GradientStyle) -> LinearGradient {
        LinearGradient(
            colors: gradient.colors.map { $0.swiftUIColor },
            startPoint: UnitPoint(x: gradient.startPoint.x, y: gradient.startPoint.y),
            endPoint: UnitPoint(x: gradient.endPoint.x, y: gradient.endPoint.y)
        )
    }
}

// MARK: - Transparency Pattern

struct TransparencyPattern: View {
    var body: some View {
        GeometryReader { geometry in
            let squareSize: CGFloat = 8
            let columns = Int(ceil(geometry.size.width / squareSize))
            let rows = Int(ceil(geometry.size.height / squareSize))

            Canvas { context, size in
                for row in 0..<rows {
                    for col in 0..<columns {
                        let isLight = (row + col) % 2 == 0
                        let rect = CGRect(
                            x: CGFloat(col) * squareSize,
                            y: CGFloat(row) * squareSize,
                            width: squareSize,
                            height: squareSize
                        )
                        context.fill(
                            Path(rect),
                            with: .color(isLight ? .white : Color(white: 0.85))
                        )
                    }
                }
            }
        }
    }
}

#Preview {
    BackgroundPicker(selectedBackground: .constant(.gradient(.oceanBlue)))
        .padding()
        .frame(width: 300)
}
