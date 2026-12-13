import Observation

/// Mutually exclusive states for loading a product.
public enum ProductDetailState: Sendable {
  /// No load has completed; allows starting or retrying a cancelled task.
  case idle
  /// A detail request is in progress.
  case loading
  /// Details have been loaded and formatted for presentation.
  case loaded(ProductViewData)
  /// Loading failed, with a message to display on the screen.
  case failed(String)
}

/// Observable, read-only access to product details.
@MainActor
public protocol ProductDetailStateReading: AnyObject, Observable {
  /// Current detail state, isolated to the main actor.
  var state: ProductDetailState { get }
}

/// State transition contract used by the detail Interactor.
@MainActor
public protocol ProductDetailStateStoring: ProductDetailStateReading {
  /// Publishes a transition in the detail loading state.
  ///
  /// - Parameter state: New state to be observed by the screen.
  func setState(_ state: ProductDetailState)
}

/// Independent, observable source of state for a detail destination.
@MainActor @Observable
public final class ProductDetailStore: ProductDetailStateStoring {
  /// Current detail state, isolated to the main actor.
  public private(set) var state: ProductDetailState = .idle
  /// Creates the Store in the ``ProductDetailState/idle`` state.
  public init() {}
  /// Publishes a transition in the detail loading state.
  ///
  /// - Parameter state: New state to be observed by the screen.
  public func setState(_ state: ProductDetailState) { self.state = state }
}
