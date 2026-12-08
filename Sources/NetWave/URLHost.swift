import Foundation

/// A host name such as api.example.com or a bracketed IPv6 address.
public struct URLHost: RawRepresentable, Hashable, Sendable {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    var httpsComponents: URLComponents? {
        guard !rawValue.isEmpty,
            rawValue.rangeOfCharacter(from: Self.invalidCharacters) == nil
        else { return nil }

        // Colons belong inside IPv6 literals. A port is not part of a host.
        if rawValue.contains(":"), !(rawValue.hasPrefix("[") && rawValue.hasSuffix("]")) {
            return nil
        }
        var components = URLComponents()
        components.scheme = "https"
        components.host = rawValue
        return components
    }

    private static let invalidCharacters = CharacterSet(charactersIn: "/?#@%\\")
        .union(.whitespacesAndNewlines)
        .union(.controlCharacters)
}
