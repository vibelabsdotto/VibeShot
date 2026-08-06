import Foundation
import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import CoreText

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Service for processing and compositing images with annotations and styling
public actor ImageProcessor {

    // MARK: - Types

    public enum ProcessingError: Error, LocalizedError, Sendable {
        case invalidImage
        case contextCreationFailed
        case renderingFailed
        case blurFailed
        case compositionFailed

        public var errorDescription: String? {
            switch self {
            case .invalidImage:
                return "The provided image is invalid"
            case .contextCreationFailed:
                return "Failed to create graphics context"
            case .renderingFailed:
                return "Failed to render the image"
            case .blurFailed:
                return "Failed to apply blur effect"
            case .compositionFailed:
                return "Failed to compose the final image"
            }
        }
    }

    // MARK: - Properties

    private let deviceFrameService: DeviceFrameService
    private let ciContext: CIContext

    // MARK: - Initialization

    public init(deviceFrameService: DeviceFrameService = DeviceFrameService()) {
        self.deviceFrameService = deviceFrameService
        self.ciContext = CIContext()
    }

    // MARK: - Public Methods

    /// Processes a render snapshot and returns the final composited image
    /// - Parameter input: Immutable snapshot of the document state to render
    /// - Returns: The final processed image
    public func processDocument(_ input: DocumentRenderInput) async throws -> PlatformImage {
        // 1. Start with the original image
        guard let cgImage = input.originalImage.cgImageRepresentation else {
            throw ProcessingError.invalidImage
        }

        let imageSize = input.originalImage.size

        // 2. Apply annotations to the screenshot
        let annotatedImage = try await applyAnnotations(
            to: cgImage,
            annotations: input.annotations,
            imageSize: imageSize
        )

        // 3. Apply corner radius if needed
        let isMacFrame = input.styling.deviceFrame?.type == .mac
        let roundedImage = try applyCornerRadius(
            to: annotatedImage,
            radius: input.styling.cornerRadius,
            imageSize: imageSize,
            topCornersOnly: false,
            bottomCornersOnly: isMacFrame
        )

        // 4. Apply device frame if specified
        let framedImage: CGImage
        let framedSize: CGSize

        if let deviceFrame = input.styling.deviceFrame {
            (framedImage, framedSize) = try await applyDeviceFrame(
                to: roundedImage,
                frame: deviceFrame,
                imageSize: imageSize
            )
        } else {
            framedImage = roundedImage
            framedSize = imageSize
        }

        // 5. Compose with background and shadow
        let finalImage = try composeWithBackground(
            image: framedImage,
            imageSize: framedSize,
            styling: input.styling
        )

        return finalImage
    }

    /// Applies a single annotation to an image
    /// - Parameters:
    ///   - annotation: The annotation to apply
    ///   - image: The image to annotate
    /// - Returns: The annotated image
    public func applyAnnotation(
        _ annotation: Annotation,
        to image: PlatformImage
    ) async throws -> PlatformImage {
        guard let cgImage = image.cgImageRepresentation else {
            throw ProcessingError.invalidImage
        }

        let result = try await applyAnnotations(
            to: cgImage,
            annotations: [annotation],
            imageSize: image.size
        )

        return platformImage(from: result, size: image.size)
    }

    /// Renders a preview of the document at a reduced scale for performance
    /// - Parameters:
    ///   - document: The document to preview
    ///   - maxDimension: Maximum dimension for the preview
    /// - Returns: Preview image
    public func renderPreview(
        of input: DocumentRenderInput,
        maxDimension: CGFloat = 800
    ) async throws -> PlatformImage {
        // For preview, we process at full quality but could optimize later
        return try await processDocument(input)
    }

    // MARK: - Annotation Application

    private func applyAnnotations(
        to cgImage: CGImage,
        annotations: [Annotation],
        imageSize: CGSize
    ) async throws -> CGImage {
        guard !annotations.isEmpty else {
            return cgImage
        }

        let width = Int(imageSize.width)
        let height = Int(imageSize.height)

        guard let context = createContext(width: width, height: height) else {
            throw ProcessingError.contextCreationFailed
        }

        // Draw the original image
        let imageRect = CGRect(origin: .zero, size: imageSize)
        context.draw(cgImage, in: imageRect)

        // Apply each annotation
        for annotation in annotations {
            try await applyAnnotation(annotation, to: context, imageSize: imageSize, originalImage: cgImage)
        }

        guard let result = context.makeImage() else {
            throw ProcessingError.renderingFailed
        }

        return result
    }

    private func applyAnnotation(
        _ annotation: Annotation,
        to context: CGContext,
        imageSize: CGSize,
        originalImage: CGImage
    ) async throws {
        let color = cgColor(from: annotation.color)

        // Transform frame from SwiftUI coordinates (origin top-left, Y down)
        // to Core Graphics coordinates (origin bottom-left, Y up)
        let flippedFrame = flipYCoordinate(annotation.frame, imageHeight: imageSize.height)

        switch annotation.type {
        case .underline:
            drawUnderline(in: context, frame: flippedFrame, color: color, properties: annotation.properties)

        case .highlight:
            drawHighlight(in: context, frame: flippedFrame, color: color)

        case .redact:
            drawRedaction(in: context, frame: flippedFrame, color: color)

        case .blur:
            try await drawBlur(
                in: context,
                sourceFrame: annotation.frame,
                destinationFrame: flippedFrame,
                imageSize: imageSize,
                originalImage: originalImage,
                properties: annotation.properties
            )

        case .strikethrough:
            drawStrikethrough(in: context, frame: flippedFrame, color: color, properties: annotation.properties)

        case .text:
            drawText(in: context, frame: flippedFrame, color: color, properties: annotation.properties)

        case .rectangle:
            drawRectangle(in: context, frame: flippedFrame, color: color, properties: annotation.properties)

        case .arrow:
            let (startPoint, endPoint) = resolvedDirectionalPoints(
                from: annotation,
                imageHeight: imageSize.height
            )
            drawArrow(
                in: context,
                startPoint: startPoint,
                endPoint: endPoint,
                color: color,
                properties: annotation.properties
            )

        case .circle:
            drawCircle(in: context, frame: flippedFrame, color: color, properties: annotation.properties)

        case .line:
            let (startPoint, endPoint) = resolvedDirectionalPoints(
                from: annotation,
                imageHeight: imageSize.height
            )
            drawLine(
                in: context,
                startPoint: startPoint,
                endPoint: endPoint,
                color: color,
                properties: annotation.properties
            )

        case .freehand:
            let points = resolvedFreehandPoints(
                from: annotation,
                imageHeight: imageSize.height
            )
            drawFreehand(
                in: context,
                points: points,
                color: color,
                properties: annotation.properties
            )
        }
    }

    // MARK: - Drawing Methods

    private func drawUnderline(
        in context: CGContext,
        frame: CGRect,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()
        context.setStrokeColor(color)
        context.setLineWidth(properties.strokeWidth)
        context.setLineCap(.round)

        let y = frame.maxY - properties.strokeWidth / 2
        context.move(to: CGPoint(x: frame.minX, y: y))
        context.addLine(to: CGPoint(x: frame.maxX, y: y))
        context.strokePath()

        context.restoreGState()
    }

    private func drawHighlight(
        in context: CGContext,
        frame: CGRect,
        color: CGColor
    ) {
        context.saveGState()
        context.setFillColor(color)
        context.setBlendMode(.multiply)
        context.fill(frame)
        context.restoreGState()
    }

    private func drawRedaction(
        in context: CGContext,
        frame: CGRect,
        color: CGColor
    ) {
        context.saveGState()
        context.setFillColor(color)
        context.fill(frame)
        context.restoreGState()
    }

    private func drawBlur(
        in context: CGContext,
        sourceFrame: CGRect,
        destinationFrame: CGRect,
        imageSize: CGSize,
        originalImage: CGImage,
        properties: AnnotationProperties
    ) async throws {
        guard imageSize.width > 0, imageSize.height > 0 else {
            return
        }

        // Annotation geometry is in document/layout units, while CGImage crop rects
        // are in pixel units. Scale source rect explicitly before cropping.
        let pixelScaleX = CGFloat(originalImage.width) / imageSize.width
        let pixelScaleY = CGFloat(originalImage.height) / imageSize.height
        let pixelSourceFrame = CGRect(
            x: sourceFrame.minX * pixelScaleX,
            y: sourceFrame.minY * pixelScaleY,
            width: sourceFrame.width * pixelScaleX,
            height: sourceFrame.height * pixelScaleY
        )

        let imageBounds = CGRect(
            x: 0,
            y: 0,
            width: CGFloat(originalImage.width),
            height: CGFloat(originalImage.height)
        )
        let cropRect = clampedIntegralCropRect(pixelSourceFrame, bounds: imageBounds)
        guard !cropRect.isEmpty,
              let croppedImage = originalImage.cropping(to: cropRect) else {
            return
        }

        let gaussianRadius = BlurCalibration.exportGaussianRadius(from: properties.blurRadius)
        let blurredCGImage = try blurImageWithCoreImage(croppedImage, blurRadius: gaussianRadius)

        context.saveGState()
        context.draw(blurredCGImage, in: destinationFrame)
        context.restoreGState()
    }

    private func blurImageWithCoreImage(
        _ image: CGImage,
        blurRadius: CGFloat
    ) throws -> CGImage {
        let inputImage = CIImage(cgImage: image)
        let filter = CIFilter.gaussianBlur()
        filter.inputImage = inputImage.clampedToExtent()
        filter.radius = Float(blurRadius)

        guard let outputImage = filter.outputImage?.cropped(to: inputImage.extent),
              let blurredImage = ciContext.createCGImage(outputImage, from: inputImage.extent) else {
            throw ProcessingError.blurFailed
        }

        return blurredImage
    }

    private func drawStrikethrough(
        in context: CGContext,
        frame: CGRect,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()
        context.setStrokeColor(color)
        context.setLineWidth(properties.strokeWidth)
        context.setLineCap(.round)

        let y = frame.midY
        context.move(to: CGPoint(x: frame.minX, y: y))
        context.addLine(to: CGPoint(x: frame.maxX, y: y))
        context.strokePath()

        context.restoreGState()
    }

    private func drawText(
        in context: CGContext,
        frame: CGRect,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        guard let text = properties.text else { return }

        context.saveGState()

        let attributes: [NSAttributedString.Key: Any] = [
            .font: platformFont(name: properties.fontName, size: properties.fontSize),
            .foregroundColor: platformColor(from: color)
        ]

        let attributedString = NSAttributedString(string: text, attributes: attributes)

        #if canImport(UIKit)
        UIGraphicsPushContext(context)
        attributedString.draw(in: frame)
        UIGraphicsPopContext()
        #elseif canImport(AppKit)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        attributedString.draw(in: frame)
        NSGraphicsContext.restoreGraphicsState()
        #endif

        context.restoreGState()
    }

    private func drawRectangle(
        in context: CGContext,
        frame: CGRect,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()

        if properties.isFilled {
            context.setFillColor(color)
            context.fill(frame)
        } else {
            context.setStrokeColor(color)
            context.setLineWidth(properties.strokeWidth)
            context.stroke(frame)
        }

        context.restoreGState()
    }

    private func drawCircle(
        in context: CGContext,
        frame: CGRect,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()

        let ellipseRect = frame

        if properties.isFilled {
            context.setFillColor(color)
            context.fillEllipse(in: ellipseRect)
        } else {
            context.setStrokeColor(color)
            context.setLineWidth(properties.strokeWidth)
            context.strokeEllipse(in: ellipseRect)
        }

        context.restoreGState()
    }

    private func drawLine(
        in context: CGContext,
        startPoint: CGPoint,
        endPoint: CGPoint,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()
        context.setStrokeColor(color)
        context.setLineWidth(properties.strokeWidth)
        context.setLineCap(.round)

        context.move(to: startPoint)
        context.addLine(to: endPoint)
        context.strokePath()

        context.restoreGState()
    }

    private func drawArrow(
        in context: CGContext,
        startPoint: CGPoint,
        endPoint: CGPoint,
        color: CGColor,
        properties: AnnotationProperties
    ) {
        context.saveGState()
        context.setStrokeColor(color)
        context.setFillColor(color)
        context.setLineWidth(properties.strokeWidth)
        context.setLineCap(.round)
        context.setLineJoin(.round)

        // Draw the line
        context.move(to: startPoint)
        context.addLine(to: endPoint)
        context.strokePath()

        // Calculate arrow head
        let angle = atan2(endPoint.y - startPoint.y, endPoint.x - startPoint.x)
        let arrowLength = properties.arrowHeadSize

        let arrowAngle: CGFloat = .pi / 6 // 30 degrees

        let arrowPoint1 = CGPoint(
            x: endPoint.x - arrowLength * cos(angle - arrowAngle),
            y: endPoint.y - arrowLength * sin(angle - arrowAngle)
        )
        let arrowPoint2 = CGPoint(
            x: endPoint.x - arrowLength * cos(angle + arrowAngle),
            y: endPoint.y - arrowLength * sin(angle + arrowAngle)
        )

        // Draw arrow head
        context.move(to: endPoint)
        context.addLine(to: arrowPoint1)
        context.addLine(to: arrowPoint2)
        context.closePath()
        context.fillPath()

        context.restoreGState()
    }

    private func drawFreehand(
        in context: CGContext,
        points: [CGPoint],
        color: CGColor,
        properties: AnnotationProperties
    ) {
        guard !points.isEmpty else {
            return
        }

        context.saveGState()
        context.setStrokeColor(color)
        context.setFillColor(color)
        context.setLineWidth(properties.strokeWidth)
        context.setLineCap(.round)
        context.setLineJoin(.round)

        if points.count == 1, let point = points.first {
            let radius = properties.strokeWidth / 2
            let dotRect = CGRect(
                x: point.x - radius,
                y: point.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            context.fillEllipse(in: dotRect)
            context.restoreGState()
            return
        }

        context.move(to: points[0])
        for point in points.dropFirst() {
            context.addLine(to: point)
        }
        context.strokePath()
        context.restoreGState()
    }

    // MARK: - Corner Radius

    private func applyCornerRadius(
        to cgImage: CGImage,
        radius: CGFloat,
        imageSize: CGSize,
        topCornersOnly: Bool = false,
        bottomCornersOnly: Bool = false
    ) throws -> CGImage {
        guard radius > 0 else {
            return cgImage
        }

        let width = Int(imageSize.width)
        let height = Int(imageSize.height)

        guard let context = createContext(width: width, height: height, withAlpha: true) else {
            throw ProcessingError.contextCreationFailed
        }

        let rect = CGRect(origin: .zero, size: imageSize)
        let path: CGPath

        if bottomCornersOnly {
            // Only round bottom corners (minY in CG coordinates = visual bottom)
            // For Mac frames: title bar covers the top, so only bottom needs rounding
            let mutablePath = CGMutablePath()
            // Start at top-left (sharp corner)
            mutablePath.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            // Top edge to top-right (sharp corner)
            mutablePath.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            // Right edge down to bottom-right rounded corner
            mutablePath.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + radius))
            mutablePath.addQuadCurve(
                to: CGPoint(x: rect.maxX - radius, y: rect.minY),
                control: CGPoint(x: rect.maxX, y: rect.minY)
            )
            // Bottom edge to bottom-left rounded corner
            mutablePath.addLine(to: CGPoint(x: rect.minX + radius, y: rect.minY))
            mutablePath.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.minY + radius),
                control: CGPoint(x: rect.minX, y: rect.minY)
            )
            mutablePath.closeSubpath()
            path = mutablePath
        } else if topCornersOnly {
            // Only round top corners (maxY in CG coordinates = visual top)
            let mutablePath = CGMutablePath()
            mutablePath.move(to: CGPoint(x: rect.minX, y: rect.minY))
            mutablePath.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
            mutablePath.addQuadCurve(
                to: CGPoint(x: rect.minX + radius, y: rect.maxY),
                control: CGPoint(x: rect.minX, y: rect.maxY)
            )
            mutablePath.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.maxY))
            mutablePath.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.maxY - radius),
                control: CGPoint(x: rect.maxX, y: rect.maxY)
            )
            mutablePath.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            mutablePath.closeSubpath()
            path = mutablePath
        } else {
            path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        }

        context.addPath(path)
        context.clip()
        context.draw(cgImage, in: rect)

        guard let result = context.makeImage() else {
            throw ProcessingError.renderingFailed
        }

        return result
    }

    // MARK: - Device Frame

    private func applyDeviceFrame(
        to cgImage: CGImage,
        frame: DeviceFrame,
        imageSize: CGSize
    ) async throws -> (CGImage, CGSize) {
        let inputImage = platformImage(from: cgImage, size: imageSize)
        let framedImage = try await deviceFrameService.applyFrame(to: inputImage, frame: frame)

        guard let framedCGImage = framedImage.cgImageRepresentation else {
            throw ProcessingError.renderingFailed
        }

        return (framedCGImage, framedImage.size)
    }

    // MARK: - Background Composition

    private func composeWithBackground(
        image: CGImage,
        imageSize: CGSize,
        styling: StylingOptions
    ) throws -> PlatformImage {
        let shadow = styling.shadow
        let layout = AnnotationCoordinateMapper.canvasLayout(contentSize: imageSize, styling: styling)

        let canvasWidth = layout.canvasSize.width
        let canvasHeight = layout.canvasSize.height
        let width = Int(canvasWidth)
        let height = Int(canvasHeight)

        guard let context = createContext(width: width, height: height, withAlpha: true) else {
            throw ProcessingError.contextCreationFailed
        }

        let canvasRect = CGRect(x: 0, y: 0, width: canvasWidth, height: canvasHeight)
        let imageRectTopLeft = layout.contentRect
        let imageRect = CGRect(
            x: imageRectTopLeft.minX,
            y: canvasHeight - imageRectTopLeft.minY - imageRectTopLeft.height,
            width: imageRectTopLeft.width,
            height: imageRectTopLeft.height
        )

        // Draw background
        drawBackground(styling.background, in: context, rect: canvasRect)

        // Draw noise overlay on background (excluding watermark area)
        if styling.noiseIntensity > 0 {
            context.saveGState()
            if styling.showWatermark {
                let badgeRect = watermarkBadgeRect(canvasRect: canvasRect)
                // Clip to canvas minus watermark badge area
                let fullPath = CGMutablePath()
                fullPath.addRect(canvasRect)
                fullPath.addRoundedRect(in: badgeRect.insetBy(dx: -4, dy: -4),
                                        cornerWidth: badgeRect.height / 2,
                                        cornerHeight: badgeRect.height / 2)
                context.addPath(fullPath)
                context.clip(using: .evenOdd)
            }
            drawNoiseOverlay(in: context, rect: canvasRect, intensity: styling.noiseIntensity)
            context.restoreGState()
        }

        // Draw the image (with shadow if needed)
        if shadow.radius > 0 {
            context.saveGState()
            context.setShadow(
                offset: CGSize(width: shadow.offsetX, height: -shadow.offsetY),
                blur: shadow.radius,
                color: cgColor(from: shadow.color).copy(alpha: shadow.opacity)
            )
            context.draw(image, in: imageRect)
            context.restoreGState()
        } else {
            context.draw(image, in: imageRect)
        }

        // Draw watermark badge if enabled
        if styling.showWatermark {
            drawWatermarkBadge(in: context, canvasRect: canvasRect)
        }

        guard let result = context.makeImage() else {
            throw ProcessingError.compositionFailed
        }

        return platformImage(from: result, size: CGSize(width: canvasWidth, height: canvasHeight))
    }

    private func drawBackground(
        _ background: CanvasBackground,
        in context: CGContext,
        rect: CGRect
    ) {
        switch background {
        case .solidColor(let color):
            context.setFillColor(cgColor(from: color))
            context.fill(rect)

        case .gradient(let gradient):
            drawGradient(gradient, in: context, rect: rect)

        case .wallpaper(let type):
            drawGradient(type.legacyFallbackGradient, in: context, rect: rect)

        case .transparent:
            context.clear(rect)
        }
    }

    private func drawGradient(
        _ gradient: GradientStyle,
        in context: CGContext,
        rect: CGRect
    ) {
        let colors = gradient.colors.map { cgColor(from: $0) } as CFArray
        let locations: [CGFloat] = gradient.colors.indices.map {
            CGFloat($0) / CGFloat(gradient.colors.count - 1)
        }

        guard let cgGradient = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: colors,
            locations: locations
        ) else {
            return
        }

        let startPoint = CGPoint(
            x: rect.minX + gradient.startPoint.x * rect.width,
            y: rect.minY + gradient.startPoint.y * rect.height
        )
        let endPoint = CGPoint(
            x: rect.minX + gradient.endPoint.x * rect.width,
            y: rect.minY + gradient.endPoint.y * rect.height
        )

        context.drawLinearGradient(
            cgGradient,
            start: startPoint,
            end: endPoint,
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
    }

    // MARK: - Noise Overlay

    private func drawNoiseOverlay(
        in context: CGContext,
        rect: CGRect,
        intensity: CGFloat
    ) {
        let width = Int(rect.width)
        let height = Int(rect.height)
        guard width > 0, height > 0 else { return }

        let ciContext = CIContext()
        guard let noiseFilter = CIFilter(name: "CIRandomGenerator"),
              let noiseImage = noiseFilter.outputImage else { return }

        // Crop to canvas size
        let cropped = noiseImage.cropped(to: CGRect(x: 0, y: 0, width: width, height: height))

        // Convert to grayscale and control intensity via alpha
        guard let monoFilter = CIFilter(name: "CIColorMatrix") else { return }
        monoFilter.setValue(cropped, forKey: kCIInputImageKey)
        let alpha = Float(intensity * 0.3) // scale down so slider feels natural
        monoFilter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputRVector")
        monoFilter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputGVector")
        monoFilter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputBVector")
        monoFilter.setValue(CIVector(x: 0, y: 0, z: 0, w: CGFloat(alpha)), forKey: "inputAVector")
        monoFilter.setValue(CIVector(x: 0, y: 0, z: 0, w: 0), forKey: "inputBiasVector")

        guard let monoOutput = monoFilter.outputImage,
              let noiseCGImage = ciContext.createCGImage(monoOutput, from: monoOutput.extent) else { return }

        context.saveGState()
        context.draw(noiseCGImage, in: rect)
        context.restoreGState()
    }

    // MARK: - Watermark

    private func watermarkBadgeRect(canvasRect: CGRect) -> CGRect {
        let scaleFactor = min(canvasRect.width, canvasRect.height) / 1000.0
        let fontSize = max(14, min(22, 18 * scaleFactor))
        let font = CTFontCreateUIFontForLanguage(.system, fontSize, nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, fontSize, nil)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: CGColor(red: 1, green: 1, blue: 1, alpha: 0.85)
        ]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "Made with VibeShot", attributes: attributes))
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let textWidth = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        let textHeight = ascent + descent
        let hPad = fontSize * 0.7
        let vPad = fontSize * 0.35
        let iconSize = textHeight + vPad
        let iconGap: CGFloat = fontSize * 0.4
        let badgeWidth = (iconSize + iconGap) + textWidth + hPad * 2
        let badgeHeight = textHeight + vPad * 2
        let margin = fontSize * 1.2
        return CGRect(
            x: canvasRect.maxX - margin - badgeWidth,
            y: canvasRect.minY + margin,
            width: badgeWidth,
            height: badgeHeight
        )
    }

    private func drawWatermarkBadge(
        in context: CGContext,
        canvasRect: CGRect
    ) {
        let text = "Made with VibeShot"

        // Scale font size proportionally to canvas size
        let scaleFactor = min(canvasRect.width, canvasRect.height) / 1000.0
        let fontSize = max(14, min(22, 18 * scaleFactor))

        // Skip watermark for very small canvases
        guard min(canvasRect.width, canvasRect.height) >= 100 else { return }

        // Load app icon from bundle resources
        let iconImage: CGImage? = {
            guard let url = Bundle.module.url(forResource: "WatermarkIcon", withExtension: "png"),
                  let provider = CGDataProvider(url: url as CFURL),
                  let image = CGImage(
                      pngDataProviderSource: provider,
                      decode: nil,
                      shouldInterpolate: true,
                      intent: .defaultIntent
                  ) else {
                return nil
            }
            return image
        }()

        let font = CTFontCreateUIFontForLanguage(.system, fontSize, nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, fontSize, nil)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: CGColor(red: 1, green: 1, blue: 1, alpha: 0.85)
        ]
        let attributedString = NSAttributedString(string: text, attributes: attributes)
        let line = CTLineCreateWithAttributedString(attributedString)

        // Measure text
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let textWidth = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
        let textHeight = ascent + descent

        // Badge geometry
        let hPad = fontSize * 0.7
        let vPad = fontSize * 0.35
        let iconSize = textHeight + vPad // icon slightly larger than text
        let iconGap: CGFloat = fontSize * 0.4
        let iconSpace: CGFloat = iconImage != nil ? iconSize + iconGap : 0
        let badgeWidth = iconSpace + textWidth + hPad * 2
        let badgeHeight = textHeight + vPad * 2
        let cornerRadius = badgeHeight / 2
        let margin = fontSize * 1.2

        // Position: bottom-right (CG coordinates: origin is bottom-left)
        let badgeX = canvasRect.maxX - margin - badgeWidth
        let badgeY = canvasRect.minY + margin
        let badgeRect = CGRect(x: badgeX, y: badgeY, width: badgeWidth, height: badgeHeight)

        context.saveGState()

        // Draw semi-transparent dark pill background
        let pillPath = CGPath(
            roundedRect: badgeRect,
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )
        context.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.35))
        context.addPath(pillPath)
        context.fillPath()

        // Draw app icon (rounded, inside the pill)
        if let iconImage {
            let iconY = badgeY + (badgeHeight - iconSize) / 2
            let iconX = badgeX + hPad
            let iconRect = CGRect(x: iconX, y: iconY, width: iconSize, height: iconSize)

            // Clip icon to circle
            context.saveGState()
            let iconClipPath = CGPath(ellipseIn: iconRect, transform: nil)
            context.addPath(iconClipPath)
            context.clip()
            context.draw(iconImage, in: iconRect)
            context.restoreGState()
        }

        // Draw text (after icon)
        let textX = badgeX + hPad + iconSpace
        let textY = badgeY + vPad + descent
        context.textPosition = CGPoint(x: textX, y: textY)
        CTLineDraw(line, context)

        context.restoreGState()
    }

    // MARK: - Coordinate Transformation

    /// Flips Y coordinate from SwiftUI coordinate system (origin top-left, Y down)
    /// to Core Graphics coordinate system (origin bottom-left, Y up)
    private func flipYCoordinate(_ frame: CGRect, imageHeight: CGFloat) -> CGRect {
        CGRect(
            x: frame.origin.x,
            y: imageHeight - frame.origin.y - frame.height,
            width: frame.width,
            height: frame.height
        )
    }

    private func flipYPoint(_ point: CGPoint, imageHeight: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: imageHeight - point.y)
    }

    private func resolvedDirectionalPoints(
        from annotation: Annotation,
        imageHeight: CGFloat
    ) -> (CGPoint, CGPoint) {
        if let startPoint = annotation.startPoint,
           let endPoint = annotation.endPoint {
            return (
                flipYPoint(startPoint, imageHeight: imageHeight),
                flipYPoint(endPoint, imageHeight: imageHeight)
            )
        }

        let fallbackFrame = annotation.frame.standardized
        return (
            flipYPoint(
                CGPoint(x: fallbackFrame.minX, y: fallbackFrame.minY),
                imageHeight: imageHeight
            ),
            flipYPoint(
                CGPoint(x: fallbackFrame.maxX, y: fallbackFrame.maxY),
                imageHeight: imageHeight
            )
        )
    }

    private func resolvedFreehandPoints(
        from annotation: Annotation,
        imageHeight: CGFloat
    ) -> [CGPoint] {
        if let pathPoints = annotation.pathPoints, !pathPoints.isEmpty {
            return pathPoints.map { flipYPoint($0, imageHeight: imageHeight) }
        }

        let fallbackFrame = annotation.frame.standardized
        return [
            flipYPoint(
                CGPoint(x: fallbackFrame.minX, y: fallbackFrame.minY),
                imageHeight: imageHeight
            ),
            flipYPoint(
                CGPoint(x: fallbackFrame.maxX, y: fallbackFrame.maxY),
                imageHeight: imageHeight
            )
        ]
    }

    private func clampedIntegralCropRect(_ rect: CGRect, bounds: CGRect) -> CGRect {
        let clampedRect = rect.standardized.intersection(bounds)
        guard !clampedRect.isNull, !clampedRect.isEmpty else {
            return .zero
        }

        let integralRect = clampedRect.integral.intersection(bounds)
        guard !integralRect.isNull, !integralRect.isEmpty else {
            return .zero
        }

        return integralRect
    }

    // MARK: - Helper Methods

    private func createContext(
        width: Int,
        height: Int,
        withAlpha: Bool = false
    ) -> CGContext? {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo: UInt32 = withAlpha
            ? CGImageAlphaInfo.premultipliedLast.rawValue
            : CGImageAlphaInfo.noneSkipLast.rawValue

        return CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo
        )
    }

    private func cgColor(from color: AnnotationColor) -> CGColor {
        CGColor(
            red: color.red,
            green: color.green,
            blue: color.blue,
            alpha: color.alpha
        )
    }

    private func platformImage(from cgImage: CGImage, size: CGSize) -> PlatformImage {
        #if canImport(UIKit)
        return UIImage(cgImage: cgImage)
        #elseif canImport(AppKit)
        return NSImage(cgImage: cgImage, size: size)
        #endif
    }

    private func platformFont(name: String, size: CGFloat) -> Any {
        #if canImport(UIKit)
        return UIFont(name: name, size: size) ?? UIFont.systemFont(ofSize: size)
        #elseif canImport(AppKit)
        return NSFont(name: name, size: size) ?? NSFont.systemFont(ofSize: size)
        #endif
    }

    private func platformColor(from cgColor: CGColor) -> Any {
        #if canImport(UIKit)
        return UIColor(cgColor: cgColor)
        #elseif canImport(AppKit)
        return NSColor(cgColor: cgColor) ?? NSColor.black
        #endif
    }
}
