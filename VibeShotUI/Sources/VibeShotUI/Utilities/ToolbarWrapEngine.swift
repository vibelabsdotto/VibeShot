import CoreGraphics

/// Pure row-packing helper used by wrapping toolbar layouts.
struct ToolbarWrapEngine {
    static func rows(
        for itemWidths: [CGFloat],
        availableWidth: CGFloat,
        spacing: CGFloat
    ) -> [[Int]] {
        guard !itemWidths.isEmpty else { return [] }

        let normalizedSpacing = max(0, spacing)
        guard availableWidth.isFinite, availableWidth > 0 else {
            return itemWidths.indices.map { [$0] }
        }

        var rows: [[Int]] = []
        var currentRow: [Int] = []
        var currentWidth: CGFloat = 0

        for index in itemWidths.indices {
            let itemWidth = max(0, itemWidths[index])

            if currentRow.isEmpty {
                currentRow = [index]
                currentWidth = itemWidth
                continue
            }

            let nextWidth = currentWidth + normalizedSpacing + itemWidth
            if nextWidth <= availableWidth {
                currentRow.append(index)
                currentWidth = nextWidth
            } else {
                rows.append(currentRow)
                currentRow = [index]
                currentWidth = itemWidth
            }
        }

        if !currentRow.isEmpty {
            rows.append(currentRow)
        }

        return rows
    }
}
