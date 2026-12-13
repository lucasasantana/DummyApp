import Foundation

/// HTTP response independent of the transport implementation.
public struct HTTPResult: Sendable {
  /// Raw response body.
  public let data: Data
  /// HTTP status code, not yet validated by the repository.
  public let statusCode: Int
  /// Creates a transport response.
  ///
  /// - Parameters:
  ///   - data: Response body returned by the server.
  ///   - statusCode: HTTP status code.
  public init(data: Data, statusCode: Int) {
    self.data = data
    self.statusCode = statusCode
  }
}

/// GET transport contract that allows replacing network access with a fake in tests.
public protocol HTTPClient: Sendable {
  /// Executes a GET request.
  ///
  /// - Parameter url: Full resource URL.
  /// - Returns: Response body and HTTP status code.
  /// - Throws: Transport or cancellation errors. A response without HTTP metadata may produce ``APIError/invalidResponse``.
  func get(_ url: URL) async throws -> HTTPResult
}

/// GET client that delegates transport and cancellation to an injected session.
///
/// Status validation and decoding belong to the repository.
public struct URLSessionHTTPClient: HTTPClient {
  private let session: URLSession
  /// Creates the client without configuring a global session.
  ///
  /// - Parameter session: Session responsible for executing requests.
  public init(session: URLSession) { self.session = session }
  /// Executes a GET request.
  ///
  /// - Parameter url: Full resource URL.
  /// - Returns: Response body and HTTP status code.
  /// - Throws: Transport or cancellation errors. A response without HTTP metadata may produce ``APIError/invalidResponse``.
  public func get(_ url: URL) async throws -> HTTPResult {
    let (data, response) = try await session.data(from: url)
    guard let response = response as? HTTPURLResponse else { throw APIError.invalidResponse }
    return HTTPResult(data: data, statusCode: response.statusCode)
  }
}
