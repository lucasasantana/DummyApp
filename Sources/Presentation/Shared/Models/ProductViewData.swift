import DummyCore
import Foundation

/// Immutable presentation snapshot shared by the catalog and detail screens.
///
/// Price, rating, and stock are already formatted. Formatting uses the current
/// locale, USD currency, and one decimal place for the rating.
public struct ProductViewData: Identifiable, Hashable, Sendable {
  /// Identifier preserved from the source product.
  public let id: Int
  /// Name displayed in the interface.
  public let title: String
  /// Description displayed on the detail screen.
  public let description: String
  /// Original category identifier.
  public let category: String
  /// Uppercase category label with hyphens replaced by spaces.
  public let categoryLabel: String
  /// Price formatted in USD, without currency conversion.
  public let price: String
  /// Rating formatted with one decimal place.
  public let rating: String
  /// Stock quantity converted to text.
  public let stock: String
  /// Product brand, when available.
  public let brand: String?
  /// URL of the thumbnail displayed in the interface.
  public let thumbnail: URL

  /// Converts domain data into content ready for presentation.
  ///
  /// - Parameter product: Product received from the repository.
  public init(product: Product) {
    id = product.id
    title = product.title
    description = product.description
    category = product.category
    categoryLabel = product.category.replacingOccurrences(of: "-", with: " ").uppercased()
    price = product.price.formatted(.currency(code: "USD"))
    rating = product.rating.formatted(.number.precision(.fractionLength(1)))
    stock = String(product.stock)
    brand = product.brand
    thumbnail = product.thumbnail
  }
}
