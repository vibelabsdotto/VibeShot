import SwiftUI

/// A lightweight wrapping layout that keeps child view order stable.
struct WrappingToolbarLayout: Layout {
    var horizontalSpacing: CGFloat
    var verticalSpacing: CGFloat

    init(horizontalSpacing: CGFloat = 12, verticalSpacing: CGFloat = 8) {
        self.horizontalSpacing = horizontalSpacing
        self.verticalSpacing = verticalSpacing
    }

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let sizes = measuredSizes(for: subviews)
        guard !sizes.isEmpty else { return .zero }

        let rows = rowIndices(for: sizes, availableWidth: proposal.width)
        return layoutSize(for: rows, sizes: sizes)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let sizes = measuredSizes(for: subviews)
        guard !sizes.isEmpty else { return }

        let widthForWrapping = bounds.width > 0 ? bounds.width : proposal.width
        let rows = rowIndices(for: sizes, availableWidth: widthForWrapping)

        var y = bounds.minY
        for row in rows {
            let rowHeight = row.map { sizes[$0].height }.max() ?? 0
            var x = bounds.minX

            for index in row {
                let size = sizes[index]
                subviews[index].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: size.width, height: size.height)
                )
                x += size.width + horizontalSpacing
            }

            y += rowHeight + verticalSpacing
        }
    }

    private func measuredSizes(for subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }

    private func rowIndices(for sizes: [CGSize], availableWidth: CGFloat?) -> [[Int]] {
        guard let availableWidth else {
            return [Array(sizes.indices)]
        }

        return ToolbarWrapEngine.rows(
            for: sizes.map(\.width),
            availableWidth: availableWidth,
            spacing: horizontalSpacing
        )
    }

    private func layoutSize(for rows: [[Int]], sizes: [CGSize]) -> CGSize {
        guard !rows.isEmpty else { return .zero }

        var maxRowWidth: CGFloat = 0
        var totalHeight: CGFloat = 0

        for rowIndex in rows.indices {
            let row = rows[rowIndex]
            guard !row.isEmpty else { continue }

            let rowWidth = row.reduce(CGFloat(0)) { partialResult, itemIndex in
                partialResult + sizes[itemIndex].width
            } + (CGFloat(max(0, row.count - 1)) * horizontalSpacing)

            let rowHeight = row.map { sizes[$0].height }.max() ?? 0

            maxRowWidth = max(maxRowWidth, rowWidth)
            totalHeight += rowHeight

            if rowIndex < rows.count - 1 {
                totalHeight += verticalSpacing
            }
        }

        return CGSize(width: maxRowWidth, height: totalHeight)
    }
}
