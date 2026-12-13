import Observation

/// Observable, read-only access to catalog state.
///
/// Views depend on this contract to avoid receiving write access.
@MainActor
public protocol ProductsStateReading: AnyObject, Observable {
  /// Current catalog snapshot, isolated to the main actor.
  var state: ProductsViewState { get }
}

/// State update contract used by the Interactor and test spies.
@MainActor
public protocol ProductsStateStoring: ProductsStateReading {
  /// Applies a synchronous state change on the main actor.
  ///
  /// - Parameter change: Change applied to the snapshot by reference, without asynchronous suspension.
  func update(_ change: (inout ProductsViewState) -> Void)
}

/// Observable source of local catalog state.
///
/// Does not execute tasks, paginate, or make network requests.
@MainActor @Observable
public final class ProductsStore: ProductsStateStoring {
  /// Current catalog snapshot, isolated to the main actor.
  public private(set) var state: ProductsViewState
  /// Creates an empty Store.
  ///
  /// - Parameter pageSize: Number of products requested per page. Defaults to 20.
  /// - Precondition: `pageSize > 0`.
  public init(pageSize: Int = 20) { state = ProductsViewState(pageSize: pageSize) }
  /// Applies a synchronous state change on the main actor.
  ///
  /// - Parameter change: Change applied to the snapshot by reference, without asynchronous suspension.
  public func update(_ change: (inout ProductsViewState) -> Void) { change(&state) }
}
