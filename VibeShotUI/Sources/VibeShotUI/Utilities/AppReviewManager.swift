#if os(iOS)
import Foundation

/// Tracks export count and controls when to request an App Store review.
struct AppReviewManager {
    private enum Keys {
        static let successfulExportCount = "appReview.successfulExportCount"
        static let hasRequestedReview = "appReview.hasRequestedReview"
    }

    static let reviewThreshold = 5

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var successfulExportCount: Int {
        defaults.integer(forKey: Keys.successfulExportCount)
    }

    var hasRequestedReview: Bool {
        defaults.bool(forKey: Keys.hasRequestedReview)
    }

    /// Records a successful export. Returns `true` if the review prompt should be shown.
    @discardableResult
    mutating func recordSuccessfulExport() -> Bool {
        let newCount = successfulExportCount + 1
        defaults.set(newCount, forKey: Keys.successfulExportCount)

        if newCount >= Self.reviewThreshold && !hasRequestedReview {
            return true
        }
        return false
    }

    mutating func markReviewRequested() {
        defaults.set(true, forKey: Keys.hasRequestedReview)
    }
}
#endif
