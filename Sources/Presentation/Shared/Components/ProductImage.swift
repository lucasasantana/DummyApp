#if os(iOS)
  import SwiftUI

  struct ProductImage: View {
    let url: URL
    var body: some View {
      AsyncImage(url: url) { phase in
        switch phase {
        case .success(let image): image.resizable().scaledToFit()
        case .failure: Image(systemName: "photo").foregroundStyle(.secondary)
        default: ProgressView()
        }
      }
      .accessibilityHidden(true)
    }
  }
#endif
