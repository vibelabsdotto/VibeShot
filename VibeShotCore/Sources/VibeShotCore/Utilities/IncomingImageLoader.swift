import Foundation

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Loads and decodes images off the calling actor.
///
/// Import entry points (URL opens, drag & drop, file panels) run on the main
/// actor; reading multi-megabyte files and decoding them there blocks the UI.
/// All I/O and decode work here happens on a background executor.
public enum IncomingImageLoader {

    public enum LoadError: Error, Sendable {
        case undecodableImage
    }

    /// Reads the file at `url` and decodes it as an image off the calling actor.
    public static func load(from url: URL) async throws -> PlatformImage {
        let data = try await Task.detached(priority: .userInitiated) {
            try Data(contentsOf: url, options: .mappedIfSafe)
        }.value
        return try await load(data: data)
    }

    /// Decodes raw image data off the calling actor.
    public static func load(data: Data) async throws -> PlatformImage {
        try await Task.detached(priority: .userInitiated) {
            guard let image = PlatformImage(data: data) else {
                throw LoadError.undecodableImage
            }
            return image
        }.value
    }
}
