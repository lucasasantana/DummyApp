#if os(iOS)
  import SwiftUI

  struct ProductsFooterView: View {
    let state: ProductsViewState
    let mode: LoadingMode
    let loadMore: @MainActor () async -> Void

    var body: some View {
      if state.isLoading {
        HStack {
          Spacer()
          ProgressView("Carregando…")
          Spacer()
        }.padding()
      } else if let error = state.errorMessage {
        VStack(alignment: .leading, spacing: 10) {
          Label(error, systemImage: "wifi.exclamationmark").foregroundStyle(.secondary)
          Button("Tentar novamente") { Task { await loadMore() } }
        }.padding(.vertical)
      } else if state.hasLoaded && state.products.isEmpty {
        ContentUnavailableView.search(text: state.activeQuery)
      } else if state.canLoadMore {
        Button {
          Task { await loadMore() }
        } label: {
          Label(
            mode == .manual ? "Carregar mais produtos" : "Continuar explorando",
            systemImage: "arrow.down"
          )
          .paginationActionStyle()
        }
      } else if state.hasLoaded {
        Label("Você explorou todos os resultados", systemImage: "checkmark.circle")
          .secondaryCaptionStyle().padding(.vertical)
      }
    }
  }
#endif
