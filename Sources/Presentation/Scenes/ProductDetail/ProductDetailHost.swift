#if os(iOS)
  import SwiftUI

  /// Owns the feature's references for the lifetime of this navigation destination.
  struct ProductDetailHost: View {
    let productID: Int
    let factory: any ProductsFeatureBuilding
    @State private var feature: ProductDetailFeature?

    var body: some View {
      Group {
        if let feature {
          ProductDetailView(store: feature.store, interactor: feature.interactor)
        } else {
          ProgressView()
        }
      }
      .task {
        if feature == nil { feature = factory.makeDetail(productID: productID) }
      }
    }
  }
#endif
