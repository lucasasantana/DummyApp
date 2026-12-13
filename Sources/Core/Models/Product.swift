import Foundation

/// Product returned by DummyJSON.
///
/// Values are immutable and can cross concurrency boundaries.
/// The price uses the API's source currency; no currency conversion is performed.
public struct Product: Decodable, Identifiable, Hashable, Sendable {
  /// Unique product identifier.
  public let id: Int
  /// Product name provided by the API.
  public let title: String
  /// Product description provided by the API.
  public let description: String
  /// Category identifier used by the API.
  public let category: String
  /// Unit price in the source currency.
  public let price: Double
  /// Average rating reported by the API.
  public let rating: Double
  /// Available stock quantity.
  public let stock: Int
  /// Brand, when provided by the API.
  public let brand: String?
  /// URL of the product thumbnail.
  public let thumbnail: URL
}

/// Page of products with pagination metadata from the server.
public struct ProductPage: Decodable, Sendable {
  /// Products received in this page, before deduplication.
  public let products: [Product]
  /// Total number of products matching the query.
  public let total: Int
  /// Number of products skipped by the server before this page.
  public let skip: Int
  /// Item limit reported in the response.
  public let limit: Int

  /// Creates a page using data returned by the repository.
  ///
  /// - Parameters:
  ///   - products: Received items, including any duplicate IDs.
  ///   - total: Total number of results for the query.
  ///   - skip: Offset of the received page.
  ///   - limit: Item limit reported in the response.
  public init(products: [Product], total: Int, skip: Int, limit: Int) {
    self.products = products
    self.total = total
    self.skip = skip
    self.limit = limit
  }
}
