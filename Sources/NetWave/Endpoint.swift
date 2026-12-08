import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// An HTTPS request together with its expected decoded response type.
public struct Endpoint<Kind: EndpointKind, Response: Decodable>: Sendable {
    public let path: String
    public let queryItems: [URLQueryItem]?
    public let httpMethod: HTTPMethod
    public let headers: [String: String]
    public let body: Data?

    public init(
        path: String,
        queryItems: [URLQueryItem]? = nil,
        httpMethod: HTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil
    ) {
        self.path = path
        self.queryItems = queryItems
        self.httpMethod = httpMethod
        self.headers = headers
        self.body = body
    }

    /// Builds a request from an unescaped path, query items, and a bare host.
    public func makeRequest(host: URLHost) -> URLRequest? {
        guard path.isEmpty || path.hasPrefix("/"),
            var components = host.httpsComponents
        else { return nil }

        components.path = path
        components.queryItems = Kind.prepare(queryItems)
        guard let url = components.url else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = httpMethod.rawValue.uppercased()
        request.httpBody = body

        var fieldNames = Set<String>()
        for (name, value) in headers {
            let fieldName = name.lowercased()
            guard !name.isEmpty, name.utf8.allSatisfy(headerNameBytes.contains),
                value.utf8.allSatisfy({ $0 == 9 || ($0 >= 32 && $0 != 127) }),
                !transportHeaderNames.contains(fieldName),
                fieldNames.insert(fieldName).inserted
            else { return nil }
            request.setValue(value, forHTTPHeaderField: name)
        }
        return request
    }
}

// RFC 9110 field names use the ASCII token grammar.
private let headerNameBytes = Set(
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-.^_`|~".utf8
)

// URLSession derives the authority and message framing from the URL and body.
private let transportHeaderNames: Set<String> = ["host", "content-length", "transfer-encoding"]
