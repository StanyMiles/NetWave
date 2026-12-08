import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The part of URLSession used by NetWave. Implement this to supply a test transport.
public protocol URLSessionProtocol: Sendable {
    func data(
        for request: URLRequest,
        delegate: (any URLSessionTaskDelegate)?
    ) async throws -> (Data, URLResponse)
}

public extension URLSessionProtocol {
    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await data(for: request, delegate: nil)
    }
}

public extension URLSessionProtocol where Self == URLSession {
    static var shared: Self { URLSession.shared }
}

extension URLSession: URLSessionProtocol {}
