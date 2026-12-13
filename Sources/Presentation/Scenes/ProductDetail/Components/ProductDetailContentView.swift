#if os(iOS)
  import SwiftUI

  struct ProductDetailContentView: View {
    let product: ProductViewData
    var body: some View {
      List {
        ProductImage(url: product.thumbnail)
          .frame(maxWidth: .infinity).frame(height: 250)
        Section {
          Text(product.title).sectionTitleStyle()
            .accessibilityIdentifier("product-detail-title")
          Text(product.price).detailPriceStyle()
          Text(product.description).foregroundStyle(.secondary)
            .accessibilityIdentifier("product-detail-description")
        }
        Section("Detalhes") {
          LabeledContent("Categoria", value: product.category)
          if let brand = product.brand { LabeledContent("Marca", value: brand) }
          LabeledContent("Avaliação", value: product.rating)
          LabeledContent("Em estoque", value: product.stock)
          LabeledContent("ID", value: String(product.id))
        }
      }
      .navigationTitle("Produto").navigationBarTitleDisplayMode(.inline)
    }
  }
#endif
