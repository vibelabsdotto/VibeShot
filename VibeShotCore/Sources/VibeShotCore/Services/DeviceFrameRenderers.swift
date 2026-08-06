import Foundation
import CoreGraphics

// MARK: - Protocol

protocol DeviceFrameRenderer: Sendable {
    func drawBody(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    )
    func drawOverlay(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    )
}

// MARK: - Phone Renderer

/// Renders a slim dark bezel phone frame with rounded corners.
struct PhoneFrameRenderer: DeviceFrameRenderer {

    func drawBody(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    ) {
        let frameSize = metadata.frameSize
        let bodyRect = CGRect(origin: .zero, size: frameSize)
        let bodyPath = CGPath(
            roundedRect: bodyRect,
            cornerWidth: metadata.bodyCornerRadius,
            cornerHeight: metadata.bodyCornerRadius,
            transform: nil
        )

        // Dark bezel body with subtle gradient for depth
        context.saveGState()
        context.addPath(bodyPath)
        context.clip()

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let highlight = CGColor(red: 0.18, green: 0.18, blue: 0.20, alpha: 1)
        let base = CGColor(red: 0.10, green: 0.10, blue: 0.12, alpha: 1)
        let shadow = CGColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1)

        if let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: [highlight, base, shadow] as CFArray,
            locations: [0.0, 0.4, 1.0]
        ) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: bodyRect.midX, y: bodyRect.maxY),
                end: CGPoint(x: bodyRect.midX, y: bodyRect.minY),
                options: []
            )
        }
        context.restoreGState()

        // Subtle edge highlight
        context.saveGState()
        context.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
        context.setLineWidth(1.0)
        context.addPath(bodyPath)
        context.strokePath()
        context.restoreGState()

        // Definition outline
        context.saveGState()
        context.setStrokeColor(CGColor(gray: 0, alpha: 0.3))
        context.setLineWidth(0.5)
        context.addPath(bodyPath)
        context.strokePath()
        context.restoreGState()
    }

    func drawOverlay(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    ) {
        // No overlay elements for the simplified phone frame
    }
}

// MARK: - Mac Renderer

/// Renders a macOS-style window frame with a title bar containing three colored dots.
struct MacFrameRenderer: DeviceFrameRenderer {

    private let titleBarHeight: CGFloat = 50

    func drawBody(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    ) {
        let frameSize = metadata.frameSize
        let bodyRect = CGRect(origin: .zero, size: frameSize)

        // Window body with rounded top corners
        let bodyPath = roundedTopCornersPath(rect: bodyRect, radius: metadata.bodyCornerRadius)

        // Very subtle border around the entire window
        context.saveGState()
        context.setStrokeColor(CGColor(gray: 0, alpha: 0.15))
        context.setLineWidth(0.5)
        context.addPath(bodyPath)
        context.strokePath()
        context.restoreGState()

        // Title bar background (dark gray)
        let titleBarCGY = frameSize.height - titleBarHeight
        let titleBarRect = CGRect(x: 0, y: titleBarCGY, width: frameSize.width, height: titleBarHeight)
        let titleBarPath = roundedTopCornersPath(rect: titleBarRect, radius: metadata.bodyCornerRadius)

        context.saveGState()
        context.addPath(titleBarPath)
        context.clip()

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let topColor = CGColor(red: 0.24, green: 0.24, blue: 0.26, alpha: 1)
        let bottomColor = CGColor(red: 0.18, green: 0.18, blue: 0.20, alpha: 1)

        if let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: [topColor, bottomColor] as CFArray,
            locations: [0.0, 1.0]
        ) {
            context.drawLinearGradient(
                gradient,
                start: CGPoint(x: titleBarRect.midX, y: titleBarRect.maxY),
                end: CGPoint(x: titleBarRect.midX, y: titleBarRect.minY),
                options: []
            )
        }
        context.restoreGState()

        // Separator line below title bar
        context.saveGState()
        context.setStrokeColor(CGColor(gray: 0, alpha: 0.25))
        context.setLineWidth(0.5)
        context.move(to: CGPoint(x: 0, y: titleBarCGY))
        context.addLine(to: CGPoint(x: frameSize.width, y: titleBarCGY))
        context.strokePath()
        context.restoreGState()
    }

    func drawOverlay(
        in context: CGContext,
        metadata: DeviceFrameService.FrameMetadata
    ) {
        let frameSize = metadata.frameSize

        // Three colored dots in title bar (CG bottom-left origin)
        let titleBarCGY = frameSize.height - titleBarHeight
        let dotRadius: CGFloat = 6
        let dotCenterY = titleBarCGY + titleBarHeight / 2
        let startX: CGFloat = 16 + dotRadius

        let dots: [(x: CGFloat, color: CGColor)] = [
            (startX, CGColor(red: 1.00, green: 0.38, blue: 0.34, alpha: 1)),        // Red (close)
            (startX + 20, CGColor(red: 1.00, green: 0.74, blue: 0.21, alpha: 1)),   // Yellow (minimize)
            (startX + 40, CGColor(red: 0.30, green: 0.85, blue: 0.40, alpha: 1)),   // Green (fullscreen)
        ]

        for dot in dots {
            let dotRect = CGRect(
                x: dot.x - dotRadius,
                y: dotCenterY - dotRadius,
                width: dotRadius * 2,
                height: dotRadius * 2
            )

            context.saveGState()
            context.setFillColor(dot.color)
            context.fillEllipse(in: dotRect)

            // Subtle inner shadow on dots
            context.setStrokeColor(CGColor(gray: 0, alpha: 0.15))
            context.setLineWidth(0.5)
            context.strokeEllipse(in: dotRect)
            context.restoreGState()
        }
    }

    // MARK: - Path Helpers

    private func roundedTopCornersPath(rect: CGRect, radius: CGFloat) -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + radius, y: rect.maxY),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY - radius),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
