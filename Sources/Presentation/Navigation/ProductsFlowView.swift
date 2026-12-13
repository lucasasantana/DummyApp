#if os(iOS)
  import SwiftUI

  public struct ProductsFlowView: View {
    private let factory: any ProductsFeatureBuilding
    private let coordinator: any ProductsCoordinating
    @State private var feature: ProductsFeature?

    public init(factory: any ProductsFeatureBuilding, coordinator: any ProductsCoordinating) {
      self.factory = factory
      self.coordinator = coordinator
    }

    public var body: some View {
      NavigationStack(path: Binding(get: { coordinator.path }, set: { coordinator.path = $0 })) {
        Group {
          if let feature {
            ProductsView(
              store: feature.store, interactor: feature.interactor, coordinator: coordinator)
          } else {
            ProgressView()
          }
        }
        .navigationDestination(for: ProductsRoute.self) { route in
          switch route {
          case .detail(let productID):
            ProductDetailHost(productID: productID, factory: factory)
          }
        }
      }
      .tint(.teal)
      .task {
        if feature == nil { feature = factory.makeProducts() }
      }
    }
  }
#endif
