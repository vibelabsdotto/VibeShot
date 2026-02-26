import SwiftUI
import PrettyShotCore

public struct StrokeWidthControl: View {
    let label: String
    @Binding var strokeWidth: CGFloat
    let compact: Bool

    public init(
        label: String = "Border",
        strokeWidth: Binding<CGFloat>,
        compact: Bool = false
    ) {
        self.label = label
        self._strokeWidth = strokeWidth
        self.compact = compact
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Theme.Dimensions.smallSpacing) {
            if !compact {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
            }

            HStack(spacing: Theme.Dimensions.smallSpacing) {
                if compact {
                    Image(systemName: "line.3.horizontal")
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondaryText)
                }

                Slider(
                    value: Binding(
                        get: { strokeWidth },
                        set: { strokeWidth = $0.rounded() }
                    ),
                    in: AnnotationProperties.strokeWidthRange,
                    step: 1
                )

                Text("\(Int(strokeWidth.rounded()))pt")
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .frame(width: compact ? 34 : 42, alignment: .trailing)
            }
        }
    }
}

#Preview {
    StrokeWidthControl(
        strokeWidth: .constant(6),
        compact: false
    )
    .padding()
    .frame(width: 260)
}
