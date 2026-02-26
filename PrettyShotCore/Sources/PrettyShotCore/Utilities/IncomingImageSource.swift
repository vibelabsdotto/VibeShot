import Foundation

/// Represents an incoming image reference for opening/importing into the editor.
public enum IncomingImageSource: Sendable, Equatable {
    case appGroupFile(name: String)
    case localFile(url: URL)
    case unsupported
}

/// Parser for URL payloads used by share-extension deep links and direct file opens.
public enum IncomingImageSourceParser {
    public static func parse(_ url: URL) -> IncomingImageSource {
        if url.isFileURL {
            return .localFile(url: url)
        }

        guard let scheme = url.scheme?.lowercased(), scheme == "prettyshot" else {
            return .unsupported
        }

        let host = url.host?.lowercased()
        guard host == "open" else {
            return .unsupported
        }

        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let fileName = components.queryItems?.first(where: { $0.name == "file" })?.value,
              !fileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .unsupported
        }

        return .appGroupFile(name: fileName)
    }
}
