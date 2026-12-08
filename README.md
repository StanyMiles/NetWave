# 🌊 NetWave

A small, dependency-free HTTPS client for Swift. Give an endpoint a path and a response type, then fetch that type with `async/await`. Underneath, NetWave uses Foundation’s `URLSession` and `JSONDecoder`.

```swift
import NetWave

struct Repository: Decodable {
    let name: String
    let description: String?
}

let netWaveRepo = Endpoint<DefaultEndpointKind, Repository>(
    path: "/repos/StanyMiles/NetWave"
)
let github = URLHost(rawValue: "api.github.com")

let repo = try await NetWave().loadData(for: netWaveRepo, host: github)
print(repo.name)  // NetWave
```

## Installation

In `Package.swift`, add NetWave 2.0.0 to the package’s `dependencies` array.

```swift
.package(url: "https://github.com/StanyMiles/NetWave.git", exact: "2.0.0")
```

Add the library product to the `dependencies` array of each target that imports NetWave.

```swift
.product(name: "NetWave", package: "NetWave")
```

In Xcode, choose **File → Add Package Dependencies**, enter `https://github.com/StanyMiles/NetWave.git`, select **Exact Version** and enter **2.0.0**. Add the **NetWave** product to your target.

Upgrading from 1.0? See **Migrating from 1.0** in the [NetWave 2.0.0 release notes](https://github.com/StanyMiles/NetWave/releases/tag/2.0.0).

| Platform | Requirements |
| --- | --- |
| Apple | Swift 6.0+ · iOS 15, macOS 12, tvOS 15, watchOS 8, or visionOS 1 and later |
| Linux | Swift 6.0+ · tested on Ubuntu 24.04 |

## Build a request

Supply a bare host name and a path beginning with `/`. Use an empty path for the host root. Pass unescaped path text and individual `URLQueryItem` values so Foundation can encode them in the appropriate URL component.

```swift
import Foundation
import NetWave

struct CreateNote: Encodable {
    let title: String
}

struct Note: Decodable {
    let id: Int
}

func createNote(title: String, host: URLHost, client: NetWave) async throws -> Note {
    let endpoint = Endpoint<DefaultEndpointKind, Note>(
        path: "/notes",
        queryItems: [URLQueryItem(name: "language", value: "en")],
        httpMethod: .post,
        headers: ["Content-Type": "application/json"],
        body: try JSONEncoder().encode(CreateNote(title: title))
    )
    return try await client.loadData(for: endpoint, host: host)
}
```

`DefaultEndpointKind` leaves query items as supplied. For an API with shared parameters, define an `EndpointKind` and implement `static func prepare(_ queryItems: [URLQueryItem]?) -> [URLQueryItem]?`. NetWave calls it when building the request.

Header names are case-insensitive. Supply each field once. NetWave reserves `Host`, `Content-Length`, and `Transfer-Encoding` for URLSession to derive from the request.

## Work with the HTTP response

Use `loadData(for:host:)` when a successful response has a JSON body. Use `data(for:host:)` when you need the status, headers, an empty body, or bytes in another format. The raw method returns every HTTP status, so the caller decides how to handle it.

```swift
let (bytes, response) = try await NetWave().data(for: netWaveRepo, host: github)
switch response.statusCode {
case 200:
    print("Received \(bytes.count) bytes")
case 304:
    print("Use the cached repository")
default:
    print("HTTP \(response.statusCode)")
}
```

| What happened | What the caller receives |
| --- | --- |
| The host, path, or header fields cannot form a request | `NetWaveError.invalidRequest` |
| The transport returns a non-HTTP response | `NetWaveError.badResponse` |
| The server returns a non-2xx HTTP status | `loadData` throws `.badResponse`. `data` returns the status and body. |
| A 2xx body is empty or does not match the model | `loadData` propagates the decoder’s error. |
| The connection fails or the task is cancelled | The transport error propagates. NetWave’s own cancellation checks throw `CancellationError`. |

## Configuration and testing

Pass a configured `URLSession` to control caching, cookies, or timeouts. Pass a `JSONDecoder` to customize date or key decoding. Both can be configured once when constructing the client.

```swift
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import NetWave

let configuration = URLSessionConfiguration.ephemeral
configuration.timeoutIntervalForRequest = 15

let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase
let client = NetWave(session: URLSession(configuration: configuration), decoder: decoder)
```

For offline tests, inject a `URLSessionProtocol` implementation. The [test transport](Tests/NetWaveTests/Mocks.swift) and [client tests](Tests/NetWaveTests/NetWaveTests.swift) show how to return an HTTP response or throw a transport error. Run the suite from the package directory with `swift test`.

### Updating from 1.0

Existing `Endpoint(path:queryItems:httpMethod:)` calls, custom endpoint kinds, and JSON-loading calls keep their spelling. The package now requires a Swift 6 toolchain. Custom `URLSessionProtocol` implementations must be `Sendable` and implement `data(for:delegate:)`. An immutable struct works for a fixed stub, and an actor can own mutable test state.

## Formatting

From the package root, run `swift format format --in-place --recursive Package.swift Sources Tests` to apply the project’s [.swift-format](.swift-format) settings.

## License

NetWave is available under the [MIT License](LICENSE).
