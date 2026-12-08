import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum NetWaveError: Error {
    /// The transport returned a non-HTTP response, or JSON loading received a non-2xx status.
    case badResponse
    /// The endpoint could not be represented as an HTTPS request.
    case invalidRequest
}

public protocol HTTPHandling {
    func loadData<Kind: EndpointKind, Response: Decodable>(
        for endpoint: Endpoint<Kind, Response>,
        host: URLHost
    ) async throws -> Response
}

public struct NetWave: HTTPHandling, Sendable {
    private let session: any URLSessionProtocol
    private let decoder: JSONDecoder

    public init(
        session: any URLSessionProtocol = .shared,
        decoder: JSONDecoder = .init()
    ) {
        self.session = session
        self.decoder = decoder
    }

    /// Decodes a JSON body after a successful HTTP status (200 through 299).
    public func loadData<Kind: EndpointKind, Response: Decodable>(
        for endpoint: Endpoint<Kind, Response>,
        host: URLHost
    ) async throws -> Response {
        let (data, response) = try await data(for: endpoint, host: host)
        guard (200...299).contains(response.statusCode) else {
            throw NetWaveError.badResponse
        }
        return try decoder.decode(Response.self, from: data)
    }

    /// Returns the body and HTTP metadata for any HTTP status, including error statuses.
    public func data<Kind: EndpointKind, Response: Decodable>(
        for endpoint: Endpoint<Kind, Response>,
        host: URLHost
    ) async throws -> (Data, HTTPURLResponse) {
        try Task.checkCancellation()
        guard let request = endpoint.makeRequest(host: host) else {
            throw NetWaveError.invalidRequest
        }
        let (data, response) = try await session.data(for: request)
        try Task.checkCancellation()
        guard let response = response as? HTTPURLResponse else {
            throw NetWaveError.badResponse
        }
        return (data, response)
    }
}
