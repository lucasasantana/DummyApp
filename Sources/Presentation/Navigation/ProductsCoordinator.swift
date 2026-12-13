import Observation

/// Lightweight product flow destination that does not carry complete models.
public enum ProductsRoute: Hashable, Codable, Sendable {
  /// Details of the product identified by the associated `productID` value.
  case detail(productID: Int)
}

/// Observable control of the product flow's navigation stack.
@MainActor
public protocol ProductsCoordinating: AnyObject, Observable {
  /// Destinations above the root, in the order they were pushed.
  ///
  /// The navigation binding also updates this collection when navigating back through the system.
  var path: [ProductsRoute] { get set }
  /// Pushes a detail destination onto the stack.
  ///
  /// - Parameter id: Identifier of the product to load at the destination.
  func showProduct(id: Int)
  /// Removes all destinations and returns to the catalog.
  func popToRoot()
}

/// Maintains a window's navigation state on the main actor.
///
/// Does not query repositories or build scene dependencies.
@MainActor @Observable
public final class ProductsCoordinator: ProductsCoordinating {
  /// Destinations above the root, in the order they were pushed.
  ///
  /// The navigation binding also updates this collection when navigating back through the system.
  public var path: [ProductsRoute] = []
  /// Creates a flow with no destinations pushed onto the stack.
  public init() {}
  /// Pushes a detail destination onto the stack.
  ///
  /// - Parameter id: Identifier of the product to load at the destination.
  public func showProduct(id: Int) { path.append(.detail(productID: id)) }
  /// Removes all destinations and returns to the catalog.
  public func popToRoot() { path.removeAll() }
}
