import Foundation

enum StylingSectionStateCodec {
    private static let separator = ","

    static func encode(_ sections: Set<StylingSection>) -> String {
        sections
            .map(\.rawValue)
            .sorted()
            .joined(separator: separator)
    }

    static func decode(_ value: String) -> Set<StylingSection> {
        let decoded = Set(
            value
                .split(separator: ",")
                .compactMap { StylingSection(rawValue: String($0)) }
        )

        return decoded.isEmpty ? [.background] : decoded
    }
}
