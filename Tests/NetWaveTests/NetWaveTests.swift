import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import NetWave
import Testing

struct NetWaveTests {
    @Test
    func loadsJSONThroughFoundationSession() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MessageProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        let result = try await NetWave(session: session).loadData(for: endpoint, host: host)
        #expect(result.displayText == "from URLSession")
    }

    @Test(arguments: [200, 201, 299])
    func decodesSuccessfulResponseWithConfiguredDecoder(_ status: Int) async throws {
        let session = StubSession { request in
            #expect(request.url?.path == "/messages/1")
            return (Data(#"{"display_text":"hello"}"#.utf8), httpResponse(status: status))
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let client = NetWave(session: session, decoder: decoder)
        let result = try await client.loadData(for: endpoint, host: host)
        #expect(result == Message(displayText: "hello"))
    }

    @Test
    func rejectsInvalidRequestBeforeTransport() async {
        let client = NetWave(
            session: StubSession { _ in
                Issue.record("Invalid request reached the transport")
                throw URLError(.badURL)
            }
        )
        await #expect(throws: NetWaveError.invalidRequest) {
            try await client.loadData(for: endpoint, host: URLHost(rawValue: ""))
        }
    }

    @Test
    func propagatesTransportError() async {
        let error = URLError(.timedOut)
        let client = NetWave(session: StubSession { _ in throw error })
        await #expect(throws: error) { try await client.loadData(for: endpoint, host: host) }
    }

    @Test
    func rejectsNonHTTPResponse() async {
        let client = NetWave(
            session: StubSession { request in
                (
                    Data(),
                    URLResponse(
                        url: try #require(request.url),
                        mimeType: nil,
                        expectedContentLength: 0,
                        textEncodingName: nil
                    )
                )
            }
        )
        await #expect(throws: NetWaveError.badResponse) {
            try await client.loadData(for: endpoint, host: host)
        }
    }

    @Test(arguments: [199, 300, 401, 503])
    func rejectsUnsuccessfulStatusBeforeDecoding(_ status: Int) async {
        let client = NetWave(session: StubSession { _ in (Data(), httpResponse(status: status)) })
        await #expect(throws: NetWaveError.badResponse) {
            try await client.loadData(for: endpoint, host: host)
        }
    }

    @Test
    func propagatesDecodingError() async {
        let client = NetWave(session: StubSession { _ in (Data(), httpResponse(status: 200)) })
        await #expect(throws: DecodingError.self) {
            try await client.loadData(for: endpoint, host: host)
        }
    }

    @Test(arguments: [204, 404])
    func returnsRawBodyAndMetadata(_ status: Int) async throws {
        let body = status == 204 ? Data() : Data("missing".utf8)
        let client = NetWave(session: StubSession { _ in (body, httpResponse(status: status)) })
        let (data, response) = try await client.data(for: endpoint, host: host)
        #expect(data == body)
        #expect(response.statusCode == status)
        #expect(response.value(forHTTPHeaderField: "X-Request-ID") == "123")
    }

    @Test
    func skipsTransportWhenAlreadyCancelled() async {
        let client = NetWave(
            session: StubSession { _ in
                Issue.record("Cancelled request reached the transport")
                return (Data(), httpResponse(status: 200))
            }
        )
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client.loadData(for: endpoint, host: host)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test
    func observesCancellationBeforeDecoding() async {
        let client = NetWave(
            session: StubSession { _ in
                withUnsafeCurrentTask { $0?.cancel() }
                return (Data(), httpResponse(status: 200))
            }
        )
        let task = Task { try await client.loadData(for: endpoint, host: host) }
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
