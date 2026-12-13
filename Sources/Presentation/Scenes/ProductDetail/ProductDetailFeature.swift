/// Presentation dependencies for one instance of the detail scene.
///
/// Groups read-only Store access and Interactor actions while keeping implementations replaceable.
@MainActor
public struct ProductDetailFeature {
  /// Observable interface for reading scene state.
  public let store: any ProductDetailStateReading
  /// Interface for actions performed by the scene.
  public let interactor: any ProductDetailInteracting
  /// Groups dependencies that have already been built for a scene.
  ///
  /// - Parameters:
  ///   - store: Observable state provided to the screen.
  ///   - interactor: Actions that can update this state.
  public init(store: any ProductDetailStateReading, interactor: any ProductDetailInteracting) {
    self.store = store
    self.interactor = interactor
  }
}
