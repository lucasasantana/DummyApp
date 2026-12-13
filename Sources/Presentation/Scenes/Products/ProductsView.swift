#if os(iOS)
  import SwiftUI

  public struct ProductsView: View {
    private let store: any ProductsStateReading
    private let interactor: any ProductsInteracting
    private let coordinator: any ProductsCoordinating
    @State private var query = ""
    @State private var loadingMode: LoadingMode = .infinite
    @State private var showInspector = false

    public init(
      store: any ProductsStateReading, interactor: any ProductsInteracting,
      coordinator: any ProductsCoordinating
    ) {
      self.store = store
      self.interactor = interactor
      self.coordinator = coordinator
    }

    private var normalizedSearchQuery: String {
      query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public var body: some View {
      List {
        Section {
          ProductsHeaderView(state: store.state, mode: $loadingMode)
        }
        Section("Catálogo") {
          ForEach(store.state.products) { product in
            Button {
              coordinator.showProduct(id: product.id)
            } label: {
              HStack {
                ProductRow(product: product)
                Image(systemName: "chevron.right").secondaryCaptionStyle()
              }
              .foregroundStyle(.primary)
            }
            .accessibilityIdentifier("product-row-\(product.id)")
            .buttonStyle(.plain)
            .task(id: loadingMode) {
              if loadingMode == .infinite {
                await interactor.loadMoreIfNeeded(appearingID: product.id)
              }
            }
          }
          ProductsFooterView(
            state: store.state, mode: loadingMode,
            loadMore: interactor.loadMore)
        }
      }
      .accessibilityIdentifier("products-catalog")
      .listStyle(.insetGrouped)
      .navigationTitle("Explorar")
      .searchable(text: $query, prompt: "Buscar produtos na API")
      .toolbar {
        ToolbarItem(placement: .primaryAction) {
          Button("Inspecionar requisição", systemImage: "curlybraces") { showInspector = true }
        }
      }
      .sheet(isPresented: $showInspector) { RequestInspectorView(state: store.state) }
      .task(id: normalizedSearchQuery) {
        await interactor.search(query: normalizedSearchQuery)
      }
      .refreshable { await interactor.reset(query: query, debounce: false) }
    }
  }
#endif
