import Foundation

/// Asynchronous access to products, independent of the concrete HTTP client.
public protocol ProductRepository: Sendable {
  /// Loads a product by its identifier.
  ///
  /// - Parameter id: Identifier of the requested product.
  /// - Returns: Product returned by the server.
  /// - Throws: Transport, HTTP status, decoding, or cancellation errors.
  func product(id: Int) async throws -> Product
  /// Loads a page of catalog items or search results.
  ///
  /// - Parameters:
  ///   - query: Search text; an empty value selects the full catalog.
  ///   - limit: Page size, greater than zero.
  ///   - skip: Initial offset, greater than or equal to zero.
  /// - Returns: Products and pagination metadata from the server.
  /// - Throws: Transport, HTTP status, decoding, or cancellation errors.
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage
}

/// Errors encountered while interpreting or validating an HTTP response.
public enum APIError: LocalizedError, Sendable {
  /// The received response does not contain HTTP metadata.
  case invalidResponse
  /// The server returned a status outside the 200...299 range.
  ///
  /// The associated value contains the received status code.
  case httpStatus(Int)

  /// Portuguese message used to present the failure.
  public var errorDescription: String? {
    switch self {
    case .invalidResponse: "O servidor retornou uma resposta inválida."
    case .httpStatus(let status): "Não foi possível carregar os produtos (HTTP \(status))."
    }
  }
}

/// Product repository that queries DummyJSON through an injected ``HTTPClient``.
public struct DummyJSONRepository: ProductRepository {
  private let client: any HTTPClient
  /// Creates the repository with a replaceable transport dependency.
  ///
  /// - Parameter client: Client that executes GET requests.
  public init(client: any HTTPClient) { self.client = client }

  /// Builds the URL for a paginated query.
  ///
  /// - Parameters:
  ///   - query: Search text; an empty value selects the full catalog.
  ///   - limit: Page size, greater than zero.
  ///   - skip: Initial offset, greater than or equal to zero.
  /// - Returns: Normalized URL provided by ``ProductsRequest``.
  /// - Precondition: `limit > 0` and `skip >= 0`.
  public static func requestURL(query: String, limit: Int, skip: Int) -> URL {
    ProductsRequest(query: query, limit: limit, skip: skip).url
  }

  /// Loads a page of catalog items or search results.
  ///
  /// - Parameters:
  ///   - query: Search text; an empty value selects the full catalog.
  ///   - limit: Page size, greater than zero.
  ///   - skip: Initial offset, greater than or equal to zero.
  /// - Returns: Products and pagination metadata from the server.
  /// - Throws: Transport, HTTP status, decoding, or cancellation errors.
  public func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    try await fetch(Self.requestURL(query: query, limit: limit, skip: skip))
  }

  /// Loads a product by its identifier.
  ///
  /// - Parameter id: Identifier of the requested product.
  /// - Returns: Product returned by the server.
  /// - Throws: Transport, HTTP status, decoding, or cancellation errors.
  public func product(id: Int) async throws -> Product {
    try await fetch(URL(string: "https://dummyjson.com/products/\(id)")!)
  }

  private func fetch<Value: Decodable & Sendable>(_ url: URL) async throws -> Value {
    let response = try await client.get(url)
    guard (200..<300).contains(response.statusCode) else {
      throw APIError.httpStatus(response.statusCode)
    }
    return try JSONDecoder().decode(Value.self, from: response.data)
  }
}
