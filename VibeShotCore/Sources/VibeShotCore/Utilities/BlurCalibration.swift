import CoreGraphics

/// Shared blur calibration used by live preview and export rendering.
public enum BlurCalibration {

    /// Maps annotation blur radius to export gaussian radius.
    public static func exportGaussianRadius(from annotationRadius: CGFloat) -> CGFloat {
        clamped(annotationRadius * 0.22, min: 4.0, max: 30.0)
    }

    /// Maps annotation blur radius to live-preview blur radius.
    public static func livePreviewRadius(from annotationRadius: CGFloat) -> CGFloat {
        clamped(annotationRadius * 0.18, min: 3.0, max: 24.0)
    }

    private static func clamped(_ value: CGFloat, min: CGFloat, max: CGFloat) -> CGFloat {
        Swift.max(min, Swift.min(max, value))
    }
}
