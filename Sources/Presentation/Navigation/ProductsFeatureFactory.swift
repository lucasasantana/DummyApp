import DummyCore

/// Replaceable composition point for the scenes in the product flow.
@MainActor
public protocol ProductsFeatureBuilding {
  /// Builds an independent instance of the catalog scene.
  ///
  /// - Returns: A new Store and Interactor connected to each other.
  func makeProducts() -> ProductsFeature
  /// Builds an independent instance of a product's detail scene.
  ///
  /// - Parameter productID: Immutable identifier associated with the destination.
  /// - Returns: A new Store and Interactor for the requested product.
  func makeDetail(productID: Int) -> ProductDetailFeature
}

/// Composes scenes using an injected shared repository and debounce strategy.
///
/// Each call creates an independent Store and Interactor.
/// The factory does not cache scenes or maintain navigation state.
@MainActor
public struct ProductsFeatureFactory: ProductsFeatureBuilding {
  private let repository: any ProductRepository
  private let delay: any SearchDelaying
  /// Defines dependencies used to compose scenes.
  ///
  /// - Parameters:
  ///   - repository: Shared source of product data.
  ///   - delay: Debounce strategy used by the catalog.
  public init(repository: any ProductRepository, delay: any SearchDelaying) {
    self.repository = repository
    self.delay = delay
  }
  /// Builds an independent instance of the catalog scene.
  ///
  /// - Returns: A new Store and Interactor connected to each other.
  public func makeProducts() -> ProductsFeature {
    let store = ProductsStore()
    return ProductsFeature(
      store: store,
      interactor: ProductsInteractor(
        store: store, repository: repository, delay: delay,
        paginationController: PaginationController(pageSize: store.state.pageSize)))
  }
  /// Builds an independent instance of a product's detail scene.
  ///
  /// - Parameter productID: Immutable identifier associated with the destination.
  /// - Returns: A new Store and Interactor for the requested product.
  public func makeDetail(productID: Int) -> ProductDetailFeature {
    let store = ProductDetailStore()
    return ProductDetailFeature(
      store: store,
      interactor: ProductDetailInteractor(
        productID: productID, store: store, repository: repository))
  }
}
