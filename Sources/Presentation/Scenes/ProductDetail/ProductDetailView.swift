#if os(iOS)
  import SwiftUI

  struct ProductDetailView: View {
    let store: any ProductDetailStateReading
    let interactor: any ProductDetailInteracting

    var body: some View {
      Group {
        switch store.state {
        case .idle, .loading:
          ProgressView("Carregando produto…")
            .accessibilityIdentifier("product-detail-loading")
        case .loaded(let product):
          ProductDetailContentView(product: product)
        case .failed(let message):
          ContentUnavailableView {
            Label("Não foi possível carregar", systemImage: "wifi.exclamationmark")
          } description: {
            Text(message)
          } actions: {
            Button("Tentar novamente") { Task { await interactor.load() } }
              .accessibilityIdentifier("product-detail-retry")
          }
        }
      }
      .navigationTitle("Produto")
      .navigationBarTitleDisplayMode(.inline)
      .task { await interactor.load() }
    }
  }
#endif
