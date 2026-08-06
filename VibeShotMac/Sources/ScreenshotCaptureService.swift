import Foundation
import AppKit
import VibeShotCore

@MainActor
final class ScreenshotCaptureService {
    static let shared = ScreenshotCaptureService()

    private var captureInProgress = false

    private init() {}

    func captureInteractiveScreenshotAndLoad() async {
        guard !captureInProgress else { return }
        captureInProgress = true
        defer { captureInProgress = false }

        NSApp.hide(nil)
        try? await Task.sleep(nanoseconds: 200_000_000)

        // Remember the pasteboard state before capturing: without this, a
        // failed or cancelled capture would import a stale clipboard image.
        let changeCountBefore = NSPasteboard.general.changeCount

        let captureSucceeded = await runInteractiveCaptureProcess()

        EditorWindowRouter.shared.focusOrOpenEditorWindow()

        // Only load the clipboard when the capture actually wrote to it.
        guard captureSucceeded, NSPasteboard.general.changeCount != changeCountBefore else { return }

        if let image = await waitForClipboardImage(timeout: 1.5, pollInterval: 0.1) {
            NotificationCenter.default.post(name: .loadImage, object: image)
        }
    }

    private func runInteractiveCaptureProcess() async -> Bool {
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            process.arguments = ["-ci"]

            do {
                try process.run()
                process.waitUntilExit()
                return process.terminationStatus == 0
            } catch {
                return false
            }
        }.value
    }

    private func waitForClipboardImage(
        timeout: TimeInterval,
        pollInterval: TimeInterval
    ) async -> NSImage? {
        let deadline = Date().addingTimeInterval(timeout)

        while Date() < deadline {
            if let image = ImageUtilities.imageFromClipboard() {
                return image
            }

            try? await Task.sleep(nanoseconds: UInt64(pollInterval * 1_000_000_000))
        }

        return ImageUtilities.imageFromClipboard()
    }
}
