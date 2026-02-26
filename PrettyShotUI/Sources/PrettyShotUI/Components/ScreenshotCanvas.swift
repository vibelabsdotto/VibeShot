import SwiftUI
import PrettyShotCore

/// Canvas view for displaying and editing the screenshot
public struct ScreenshotCanvas: View {
    @Bindable var viewModel: EditorViewModel

    // Zoom/Pan state
    @State private var scale: CGFloat = 1.0
    @State private var offset: CGSize = .zero
    @State private var accumulatedOffset: CGSize = .zero
    @GestureState private var magnifyBy: CGFloat = 1.0

    // Drawing state - stored in CANVAS coordinates
    @State private var drawingStartCanvas: CGPoint?
    @State private var currentDrawingEndCanvas: CGPoint?
    @State private var currentDrawingRectCanvas: CGRect?
    @State private var currentFreehandPointsCanvas: [CGPoint] = []
    private let freehandMinimumPointDistance: CGFloat = 1.5

    public init(viewModel: EditorViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        GeometryReader { geometry in
            let containerSize = geometry.size

            ZStack {
                // Shared canvas backdrop for iOS and macOS
                Theme.Gradients.canvasBackdrop
                    .ignoresSafeArea()

                // Preview image
                if let previewImage = viewModel.previewImage {
                    imageView(previewImage, containerSize: containerSize)
                } else if viewModel.isProcessing {
                    loadingView
                } else {
                    emptyStateView
                }

                if let previewImage = viewModel.previewImage,
                   viewModel.selectedTool == .blur,
                   let rect = currentDrawingRectCanvas {
                    liveBlurPreviewLayer(previewImage, rect: rect, containerSize: containerSize)
                }

                // Drawing overlay - in CANVAS coordinates (same as gesture)
                if let tool = viewModel.selectedTool {
                    if tool == .freehand {
                        if currentFreehandPointsCanvas.count > 1 {
                            drawingFreehandOverlay(points: currentFreehandPointsCanvas)
                        }
                    } else if isDirectionalTool(tool) {
                        if let start = drawingStartCanvas,
                           let end = currentDrawingEndCanvas {
                            drawingDirectionalOverlay(tool: tool, start: start, end: end)
                        }
                    } else if let rect = currentDrawingRectCanvas {
                        drawingOverlay(rect: rect)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.Gradients.canvasBackdrop)
            .clipped()
            .coordinateSpace(name: "canvas")
            .gesture(
                canvasGesture(containerSize: containerSize)
            )
            .simultaneousGesture(magnificationGesture)
            .onChange(of: CanvasAutoFitPolicy.triggerKey(for: viewModel.document)) { _, _ in
                resetViewportState()
            }
        }
    }

    // MARK: - Image View

    @ViewBuilder
    private func imageView(_ image: PlatformImage, containerSize: CGSize) -> some View {
        let imageSize = image.size
        let fitScale = AnnotationCoordinateMapper.fitScale(
            previewImageSize: imageSize,
            containerSize: containerSize
        )
        let totalScale = fitScale * scale * magnifyBy
        let displayWidth = imageSize.width * totalScale
        let displayHeight = imageSize.height * totalScale

        Image(platformImage: image)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: displayWidth, height: displayHeight)
            .offset(offset)
    }

    @ViewBuilder
    private func liveBlurPreviewLayer(_ image: PlatformImage, rect: CGRect, containerSize: CGSize) -> some View {
        let blurRadius = BlurCalibration.livePreviewRadius(from: viewModel.annotationProperties.blurRadius)

        ZStack {
            imageView(image, containerSize: containerSize)
                .blur(radius: blurRadius)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .mask(
            Rectangle()
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
        )
        .allowsHitTesting(false)
    }

    // MARK: - Coordinate Calculations

    private func calculateFitScale(imageSize: CGSize, containerSize: CGSize) -> CGFloat {
        AnnotationCoordinateMapper.fitScale(
            previewImageSize: imageSize,
            containerSize: containerSize
        )
    }

    /// Calculate where the preview image is displayed in canvas coordinates
    private func calculatePreviewImageRect(
        previewImageSize: CGSize,
        containerSize: CGSize,
        totalScale: CGFloat
    ) -> CGRect {
        AnnotationCoordinateMapper.previewRect(
            previewImageSize: previewImageSize,
            containerSize: containerSize,
            totalScale: totalScale,
            panOffset: offset
        )
    }

    // MARK: - Gestures

    private func canvasGesture(containerSize: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("canvas"))
            .onChanged { value in
                if let selectedTool = viewModel.selectedTool {
                    // Drawing mode - store in canvas coordinates
                    if drawingStartCanvas == nil {
                        drawingStartCanvas = value.startLocation
                    }
                    if selectedTool == .freehand {
                        if currentFreehandPointsCanvas.isEmpty {
                            currentFreehandPointsCanvas.append(value.startLocation)
                        }
                        appendFreehandPointIfNeeded(value.location)
                        currentDrawingEndCanvas = nil
                        currentDrawingRectCanvas = nil
                    } else if let start = drawingStartCanvas {
                        currentDrawingEndCanvas = value.location
                        currentDrawingRectCanvas = CGRect(from: start, to: value.location)
                    }
                } else {
                    // Pan mode
                    offset = CGSize(
                        width: accumulatedOffset.width + value.translation.width,
                        height: accumulatedOffset.height + value.translation.height
                    )
                }
            }
            .onEnded { value in
                defer {
                    drawingStartCanvas = nil
                    currentDrawingEndCanvas = nil
                    currentDrawingRectCanvas = nil
                    currentFreehandPointsCanvas = []
                }

                guard let tool = viewModel.selectedTool else {
                    accumulatedOffset = offset
                    return
                }

                guard let document = viewModel.document,
                      let previewImage = viewModel.previewImage else { return }

                let startCanvas = value.startLocation
                let endCanvas = value.location
                let canvasRect = CGRect(from: startCanvas, to: endCanvas)

                let originalImageSize = document.originalImage.size
                let previewImageSize = previewImage.size

                let fitScale = calculateFitScale(imageSize: previewImageSize, containerSize: containerSize)
                let totalScale = fitScale * scale * magnifyBy

                // Where the preview image is displayed in canvas
                let previewRect = calculatePreviewImageRect(
                    previewImageSize: previewImageSize,
                    containerSize: containerSize,
                    totalScale: totalScale
                )

                // Where the original image sits within the preview (in preview-image coordinates)
                let originalWithinPreview = AnnotationCoordinateMapper.originalImageRectInPreview(
                    originalImageSize: originalImageSize,
                    styling: document.styling
                )

                if tool == .freehand {
                    let canvasPoints = finalizedFreehandPoints(
                        start: startCanvas,
                        end: endCanvas
                    )
                    let imagePoints = canvasPoints.map { point in
                        AnnotationCoordinateMapper.canvasPointToOriginalImagePoint(
                            canvasPoint: point,
                            previewRect: previewRect,
                            previewImageSize: previewImageSize,
                            originalImageRectInPreview: originalWithinPreview,
                            originalImageSize: originalImageSize
                        )
                    }
                    let deduplicatedPoints = deduplicatedPoints(
                        imagePoints,
                        minimumDistance: 0.5
                    )
                    guard deduplicatedPoints.count > 1 else {
                        return
                    }

                    let annotation = Annotation(
                        type: tool,
                        frame: boundingRect(for: deduplicatedPoints),
                        color: viewModel.selectedColor,
                        properties: viewModel.annotationProperties,
                        pathPoints: deduplicatedPoints
                    )
                    viewModel.addAnnotation(annotation)
                    return
                }

                // Convert canvas coordinates to original image coordinates
                let imageCoordRect = AnnotationCoordinateMapper.canvasRectToOriginalImageRect(
                    canvasRect: canvasRect,
                    previewRect: previewRect,
                    previewImageSize: previewImageSize,
                    originalImageRectInPreview: originalWithinPreview,
                    originalImageSize: originalImageSize
                )

                let startPoint: CGPoint?
                let endPoint: CGPoint?
                if isDirectionalTool(tool) {
                    startPoint = AnnotationCoordinateMapper.canvasPointToOriginalImagePoint(
                        canvasPoint: startCanvas,
                        previewRect: previewRect,
                        previewImageSize: previewImageSize,
                        originalImageRectInPreview: originalWithinPreview,
                        originalImageSize: originalImageSize
                    )
                    endPoint = AnnotationCoordinateMapper.canvasPointToOriginalImagePoint(
                        canvasPoint: endCanvas,
                        previewRect: previewRect,
                        previewImageSize: previewImageSize,
                        originalImageRectInPreview: originalWithinPreview,
                        originalImageSize: originalImageSize
                    )
                } else {
                    startPoint = nil
                    endPoint = nil
                }

                let annotation = Annotation(
                    type: tool,
                    frame: imageCoordRect,
                    color: tool == .highlight ? .highlightYellow : viewModel.selectedColor,
                    properties: viewModel.annotationProperties,
                    startPoint: startPoint,
                    endPoint: endPoint
                )
                viewModel.addAnnotation(annotation)
            }
    }

    private var magnificationGesture: some Gesture {
        MagnifyGesture()
            .updating($magnifyBy) { value, state, _ in
                state = value.magnification
            }
            .onEnded { value in
                scale = min(max(scale * value.magnification, 0.5), 3.0)
            }
    }

    // MARK: - Drawing Overlay (in canvas coordinates)

    @ViewBuilder
    private func drawingOverlay(rect: CGRect) -> some View {
        let tool = viewModel.selectedTool ?? .rectangle
        let color = tool == .highlight ? viewModel.selectedColor.swiftUIColor.opacity(0.4) : viewModel.selectedColor.swiftUIColor

        Group {
            switch tool {
            case .rectangle, .redact:
                Rectangle()
                    .stroke(color, lineWidth: viewModel.annotationProperties.strokeWidth)
                    .background(tool == .redact ? color : Color.clear)
                    .frame(width: rect.width, height: rect.height)

            case .blur:
                Rectangle()
                    .stroke(Color.white.opacity(0.7), lineWidth: 1.5)
                    .background(Color.white.opacity(0.05))
                    .frame(width: rect.width, height: rect.height)

            case .circle:
                Ellipse()
                    .stroke(color, lineWidth: viewModel.annotationProperties.strokeWidth)
                    .frame(width: rect.width, height: rect.height)

            case .highlight:
                Rectangle()
                    .fill(color)
                    .frame(width: rect.width, height: rect.height)

            case .line, .arrow:
                Path { path in
                    path.move(to: CGPoint(x: 0, y: 0))
                    path.addLine(to: CGPoint(x: rect.width, y: rect.height))
                }
                .stroke(color, lineWidth: viewModel.annotationProperties.strokeWidth)
                .frame(width: rect.width, height: rect.height)

            case .underline, .strikethrough:
                Rectangle()
                    .fill(color)
                    .frame(width: rect.width, height: viewModel.annotationProperties.strokeWidth)

            case .text:
                Rectangle()
                    .stroke(color.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [5]))
                    .frame(width: rect.width, height: rect.height)

            case .freehand:
                Path { path in
                    path.move(to: CGPoint(x: 0, y: rect.height / 2))
                    path.addLine(to: CGPoint(x: rect.width, y: rect.height / 2))
                }
                .stroke(
                    color,
                    style: StrokeStyle(
                        lineWidth: viewModel.annotationProperties.strokeWidth,
                        lineCap: .round,
                        lineJoin: .round
                    )
                )
                .frame(width: rect.width, height: rect.height)
            }
        }
        // Position at the CENTER of the rect in canvas coordinates
        .position(x: rect.midX, y: rect.midY)
    }

    @ViewBuilder
    private func drawingDirectionalOverlay(tool: AnnotationType, start: CGPoint, end: CGPoint) -> some View {
        let color = tool == .highlight ? viewModel.selectedColor.swiftUIColor.opacity(0.4) : viewModel.selectedColor.swiftUIColor

        Path { path in
            path.move(to: start)
            path.addLine(to: end)

            guard tool == .arrow else { return }
            let angle = atan2(end.y - start.y, end.x - start.x)
            let arrowLength = viewModel.annotationProperties.arrowHeadSize
            let arrowAngle: CGFloat = .pi / 6

            let arrowPoint1 = CGPoint(
                x: end.x - arrowLength * cos(angle - arrowAngle),
                y: end.y - arrowLength * sin(angle - arrowAngle)
            )
            let arrowPoint2 = CGPoint(
                x: end.x - arrowLength * cos(angle + arrowAngle),
                y: end.y - arrowLength * sin(angle + arrowAngle)
            )

            path.move(to: end)
            path.addLine(to: arrowPoint1)
            path.move(to: end)
            path.addLine(to: arrowPoint2)
        }
        .stroke(
            color,
            style: StrokeStyle(
                lineWidth: viewModel.annotationProperties.strokeWidth,
                lineCap: .round,
                lineJoin: .round
            )
        )
    }

    @ViewBuilder
    private func drawingFreehandOverlay(points: [CGPoint]) -> some View {
        let color = viewModel.selectedColor.swiftUIColor

        Path { path in
            guard let first = points.first else {
                return
            }

            path.move(to: first)
            for point in points.dropFirst() {
                path.addLine(to: point)
            }
        }
        .stroke(
            color,
            style: StrokeStyle(
                lineWidth: viewModel.annotationProperties.strokeWidth,
                lineCap: .round,
                lineJoin: .round
            )
        )
    }

    private func appendFreehandPointIfNeeded(_ point: CGPoint) {
        if let lastPoint = currentFreehandPointsCanvas.last,
           distance(from: lastPoint, to: point) < freehandMinimumPointDistance {
            return
        }
        currentFreehandPointsCanvas.append(point)
    }

    private func finalizedFreehandPoints(start: CGPoint, end: CGPoint) -> [CGPoint] {
        var points = currentFreehandPointsCanvas
        if points.isEmpty {
            points.append(start)
        }

        if let last = points.last, distance(from: last, to: end) >= freehandMinimumPointDistance {
            points.append(end)
        } else if points.count == 1, let first = points.first, distance(from: first, to: end) > 0 {
            points.append(end)
        }
        return points
    }

    private func deduplicatedPoints(_ points: [CGPoint], minimumDistance: CGFloat) -> [CGPoint] {
        guard let first = points.first else {
            return []
        }

        var deduped: [CGPoint] = [first]
        for point in points.dropFirst() {
            guard let last = deduped.last else { continue }
            if distance(from: last, to: point) >= minimumDistance {
                deduped.append(point)
            }
        }

        if let lastSourcePoint = points.last,
           let lastDedupedPoint = deduped.last,
           lastSourcePoint != lastDedupedPoint {
            deduped.append(lastSourcePoint)
        }

        return deduped
    }

    private func boundingRect(for points: [CGPoint]) -> CGRect {
        guard let first = points.first else {
            return .zero
        }

        var minX = first.x
        var minY = first.y
        var maxX = first.x
        var maxY = first.y

        for point in points.dropFirst() {
            minX = min(minX, point.x)
            minY = min(minY, point.y)
            maxX = max(maxX, point.x)
            maxY = max(maxY, point.y)
        }

        return CGRect(
            x: minX,
            y: minY,
            width: max(maxX - minX, 1),
            height: max(maxY - minY, 1)
        )
    }

    private func distance(from start: CGPoint, to end: CGPoint) -> CGFloat {
        hypot(end.x - start.x, end.y - start.y)
    }

    private func isDirectionalTool(_ tool: AnnotationType) -> Bool {
        tool == .line || tool == .arrow
    }

    private func resetViewportState() {
        scale = 1
        offset = .zero
        accumulatedOffset = .zero
        drawingStartCanvas = nil
        currentDrawingEndCanvas = nil
        currentDrawingRectCanvas = nil
        currentFreehandPointsCanvas = []
    }

    // MARK: - Empty State

    private var emptyStateView: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            Image(systemName: "photo.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(Theme.Colors.secondaryText)

            Text("Drop a screenshot here")
                .font(.headline)
                .foregroundStyle(Theme.Colors.text)

            Text("or paste from clipboard")
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)

            #if os(macOS)
            HStack(spacing: 4) {
                Text("Press")
                Text("⌘V")
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Theme.Colors.tertiaryBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                Text("to paste")
            }
            .font(.caption)
            .foregroundStyle(Theme.Colors.secondaryText)
            #endif
        }
    }

    // MARK: - Loading View

    private var loadingView: some View {
        VStack(spacing: Theme.Dimensions.spacing) {
            ProgressView()
                .scaleEffect(1.5)

            Text("Processing...")
                .font(.subheadline)
                .foregroundStyle(Theme.Colors.secondaryText)
        }
    }
}

// MARK: - Platform Image to SwiftUI Image

extension Image {
    init(platformImage: PlatformImage) {
        #if os(iOS)
        self.init(uiImage: platformImage)
        #else
        self.init(nsImage: platformImage)
        #endif
    }
}

#Preview {
    ScreenshotCanvas(viewModel: EditorViewModel())
        .frame(width: 600, height: 400)
}
