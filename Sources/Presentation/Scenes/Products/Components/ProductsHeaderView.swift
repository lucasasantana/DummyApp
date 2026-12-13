#if os(iOS)
  import SwiftUI

  struct ProductsHeaderView: View {
    let state: ProductsViewState
    @Binding var mode: LoadingMode

    var body: some View {
      VStack(alignment: .leading, spacing: 12) {
        Label("DUMMY LAB", systemImage: "square.stack.3d.up.fill").labBrandStyle()
        Text("Explore. Role. Descubra.").sectionTitleStyle()
        Text("Um laboratório de dados, uma página por vez.").supportingTextStyle()
        Picker("Carregamento", selection: $mode) {
          ForEach(LoadingMode.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        HStack {
          Text("\(state.products.count) de \(state.total) produtos")
          Spacer()
          Text("\(state.pageSize) por página")
        }
        .paginationSummaryStyle()
      }
      .padding(.vertical, 8)
    }
  }
#endif
