#if os(iOS)
  import SwiftUI

  struct ProductRow: View {
    let product: ProductViewData
    var body: some View {
      HStack(spacing: 14) {
        ProductImage(url: product.thumbnail)
          .productThumbnailStyle()
        VStack(alignment: .leading, spacing: 6) {
          Text(product.categoryLabel)
            .categoryLabelStyle()
          Text(product.title).productTitleStyle()
          HStack {
            Text(product.price).productPriceStyle()
            Spacer()
            Label(product.rating, systemImage: "star.fill")
              .secondaryCaptionStyle()
          }
        }
      }.padding(.vertical, 6)
    }
  }
#endif
