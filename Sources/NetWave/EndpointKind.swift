import Foundation

public protocol EndpointKind {
    static func prepare(_ queryItems: [URLQueryItem]?) -> [URLQueryItem]?
}

/// Passes query items through unchanged.
public enum DefaultEndpointKind: EndpointKind {
    public static func prepare(_ queryItems: [URLQueryItem]?) -> [URLQueryItem]? {
        queryItems
    }
}
