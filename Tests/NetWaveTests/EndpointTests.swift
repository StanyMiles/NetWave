import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import NetWave
import Testing

struct EndpointTests {
    enum Paged: EndpointKind {
        static func prepare(_ queryItems: [URLQueryItem]?) -> [URLQueryItem]? {
            (queryItems ?? []) + [URLQueryItem(name: "page", value: "2")]
        }
    }

    @Test
    func buildsHTTPSRequestWithPreparedQuery() throws {
        let query = URLQueryItem(name: "q", value: "a & b")
        let body = Data("payload".utf8)
        let endpoint = Endpoint<Paged, Message>(
            path: "/a file",
            queryItems: [query],
            httpMethod: .post,
            headers: ["Content-Type": "text/plain"],
            body: body
        )
        let request = try #require(endpoint.makeRequest(host: host))
        #expect(request.url?.absoluteString == "https://example.com/a%20file?q=a%20%26%20b&page=2")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
        #expect(request.httpBody == body)
    }

    @Test(arguments: [
        "", "not a url", "https://example.com", "example.com/path",
        "example.com:443", "user@example.com", "example.com?x", "example.com#x",
    ])
    func rejectsInvalidHost(_ name: String) {
        #expect(endpoint.makeRequest(host: URLHost(rawValue: name)) == nil)
    }

    @Test(arguments: ["localhost", "127.0.0.1", "[::1]", "café.example"])
    func acceptsBareHosts(_ name: String) {
        #expect(endpoint.makeRequest(host: URLHost(rawValue: name))?.url?.scheme == "https")
    }

    @Test
    func keepsPathSeparateFromHostAndQuery() throws {
        let endpoint = Endpoint<DefaultEndpointKind, Message>(path: "//images.example/a?b#c")
        let request = try #require(endpoint.makeRequest(host: host))
        #expect(request.url?.absoluteString == "https://example.com//images.example/a%3Fb%23c")
        #expect(request.httpMethod == "GET")
        #expect(request.httpBody == nil)
    }

    @Test
    func rejectsRelativePath() {
        let endpoint = Endpoint<DefaultEndpointKind, Message>(path: "messages/1")
        #expect(endpoint.makeRequest(host: host) == nil)
    }

    @Test(arguments: [
        ["Bad Name": "value"], ["": "value"], ["X-Note": "two\nlines"],
        ["X-Note": "one", "x-note": "two"], ["HOST": "example.com"],
        ["Content-Length": "3"], ["Transfer-Encoding": "chunked"],
    ])
    func rejectsInvalidHeaders(_ headers: [String: String]) {
        let endpoint = Endpoint<DefaultEndpointKind, Message>(path: "/", headers: headers)
        #expect(endpoint.makeRequest(host: host) == nil)
    }
}
