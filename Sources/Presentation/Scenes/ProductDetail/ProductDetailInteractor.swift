import DummyCore
import Foundation

/// Action for loading the details of a product.
@MainActor
public protocol ProductDetailInteracting: AnyObject {
  /// Loads the product or retries a request that failed.
  ///
  /// Ignores concurrent calls and products that have already loaded. Publishes failures to the Store
  /// and returns to the initial state when the task is cancelled, without publishing late data.
  func load() async
}

/// Coordinates loading a product associated with the destination ID.
///
/// The identifier is immutable throughout this Interactor's lifetime.
@MainActor
public final class ProductDetailInteractor: ProductDetailInteracting {
  private let productID: Int
  private let store: any ProductDetailStateStoring
  private let repository: any ProductRepository
  private var isLoading = false

  /// Creates independent loading behavior for a detail destination.
  ///
  /// - Parameters:
  ///   - productID: Identifier used to query the repository.
  ///   - store: Destination for loading state transitions.
  ///   - repository: Source of product details.
  public init(
    productID: Int, store: any ProductDetailStateStoring, repository: any ProductRepository
  ) {
    self.productID = productID
    self.store = store
    self.repository = repository
  }

  /// Loads the product or retries a request that failed.
  ///
  /// Ignores concurrent calls and products that have already loaded. Publishes failures to the Store
  /// and returns to the initial state when the task is cancelled, without publishing late data.
  public func load() async {
    guard !isLoading, !Task.isCancelled else { return }
    if case .loaded = store.state { return }
    isLoading = true
    store.setState(.loading)
    defer { isLoading = false }
    do {
      let product = try await repository.product(id: productID)
      try Task.checkCancellation()
      store.setState(.loaded(ProductViewData(product: product)))
    } catch {
      if Task.isCancelled || error is CancellationError {
        store.setState(.idle)
      } else {
        store.setState(.failed(error.localizedDescription))
      }
    }
  }
}
