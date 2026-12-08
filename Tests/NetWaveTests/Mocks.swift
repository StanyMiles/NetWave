import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import NetWave

struct StubSession: URLSessionProtocol {
    let handler: @Sendable (URLRequest) async throws -> (Data, URLResponse)

    func data(
        for request: URLRequest,
        delegate: (any URLSessionTaskDelegate)?
    ) async throws -> (Data, URLResponse) {
        try await handler(request)
    }
}

struct Message: Decodable, Equatable {
    let displayText: String
}

let host = URLHost(rawValue: "example.com")
let endpoint = Endpoint<DefaultEndpointKind, Message>(path: "/messages/1")

func httpResponse(status: Int) -> HTTPURLResponse {
    HTTPURLResponse(
        url: URL(string: "https://example.com/messages/1")!,
        statusCode: status,
        httpVersion: "HTTP/1.1",
        headerFields: ["X-Request-ID": "123"]
    )!
}

final class MessageProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        client?.urlProtocol(
            self,
            didReceive: httpResponse(status: 200),
            cacheStoragePolicy: .notAllowed
        )
        client?.urlProtocol(self, didLoad: Data(#"{"displayText":"from URLSession"}"#.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
