/// Presentation dependencies for one instance of the catalog scene.
///
/// Groups read-only Store access and Interactor actions while keeping implementations replaceable.
@MainActor
public struct ProductsFeature {
  /// Observable interface for reading scene state.
  public let store: any ProductsStateReading
  /// Interface for actions performed by the scene.
  public let interactor: any ProductsInteracting
  /// Groups dependencies that have already been built for a scene.
  ///
  /// - Parameters:
  ///   - store: Observable state provided to the screen.
  ///   - interactor: Actions that can update this state.
  public init(store: any ProductsStateReading, interactor: any ProductsInteracting) {
    self.store = store
    self.interactor = interactor
  }
}
