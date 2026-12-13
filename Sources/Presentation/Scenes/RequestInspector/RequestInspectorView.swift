#if os(iOS)
  import SwiftUI

  struct RequestInspectorView: View {
    let state: ProductsViewState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
      NavigationStack {
        Form {
          Section("Última requisição • GET") {
            Text(state.lastRequestURL?.absoluteString ?? "Nenhuma requisição enviada")
              .diagnosticTextStyle()
          }
          Section("Paginação") {
            LabeledContent("Carregados", value: String(state.products.count))
            LabeledContent("Total", value: String(state.total))
            LabeledContent("Próximo skip", value: String(state.nextOffset))
            LabeledContent("Limit", value: String(state.pageSize))
          }
          Section("Arquitetura") {
            Text("View → Interactor → Repository; Store → View")
              .diagnosticTextStyle()
            Text(
              "Estado local da tela, isolado no MainActor. Busca com debounce de 350 ms e descarte de respostas de gerações anteriores."
            )
          }
        }
        .navigationTitle("Por dentro da API")
        .toolbar { Button("Concluir") { dismiss() } }
      }
    }
  }
#endif
