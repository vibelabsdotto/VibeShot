import Foundation
import VibeShotCore

enum CanvasAutoFitPolicy {
    struct TriggerKey: Equatable {
        let documentID: UUID
        let aspectRatio: AspectRatio?
        let frameType: DeviceFrameType?
    }

    static func triggerKey(
        documentID: UUID?,
        aspectRatio: AspectRatio?,
        frameType: DeviceFrameType?
    ) -> TriggerKey? {
        guard let documentID else {
            return nil
        }

        return TriggerKey(
            documentID: documentID,
            aspectRatio: aspectRatio,
            frameType: frameType
        )
    }

    @MainActor
    static func triggerKey(for document: ScreenshotDocument?) -> TriggerKey? {
        triggerKey(
            documentID: document?.id,
            aspectRatio: document?.styling.aspectRatio,
            frameType: document?.styling.deviceFrame?.type
        )
    }
}
