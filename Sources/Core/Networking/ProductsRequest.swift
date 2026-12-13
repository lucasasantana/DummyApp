import Foundation

/// Paginated query that selects either the catalog or remote search.
public struct ProductsRequest: Sendable {
  /// Search text with leading and trailing whitespace and newlines removed.
  public let query: String
  /// Maximum number of items requested per page.
  public let limit: Int
  /// Starting offset of the requested page.
  public let skip: Int

  /// Normalizes the query and validates pagination parameters.
  ///
  /// - Parameters:
  ///   - query: Search text; an empty value selects the full catalog.
  ///   - limit: Page size, greater than zero.
  ///   - skip: Initial offset, greater than or equal to zero.
  /// - Precondition: `limit > 0` and `skip >= 0`.
  public init(query: String, limit: Int, skip: Int) {
    precondition(limit > 0 && skip >= 0)
    self.query = query.trimmingCharacters(in: .whitespacesAndNewlines)
    self.limit = limit
    self.skip = skip
  }

  /// URL containing `limit`, `skip`, and the search parameter `q` when applicable.
  ///
  /// An empty query uses `/products`; other queries use `/products/search`.
  public var url: URL {
    var components = URLComponents(string: "https://dummyjson.com")!
    components.path = query.isEmpty ? "/products" : "/products/search"
    components.queryItems = [
      URLQueryItem(name: "limit", value: String(limit)),
      URLQueryItem(name: "skip", value: String(skip)),
    ]
    if !query.isEmpty { components.queryItems?.append(URLQueryItem(name: "q", value: query)) }
    return components.url!
  }
}
