#if os(iOS)
  import SwiftUI

  /// Each window owns a separate coordinator; the repository may be shared.
  public struct ProductsScene: View {
    private let factory: any ProductsFeatureBuilding
    @State private var coordinator = ProductsCoordinator()

    public init(factory: any ProductsFeatureBuilding) { self.factory = factory }

    public var body: some View {
      ProductsFlowView(factory: factory, coordinator: coordinator)
    }
  }
#endif
