#if os(iOS)
  import SwiftUI

  extension View {
    func secondaryCaptionStyle() -> some View { font(.caption).foregroundStyle(.secondary) }
    func paginationSummaryStyle() -> some View {
      font(.caption.monospacedDigit()).foregroundStyle(.secondary)
    }
    func labBrandStyle() -> some View { font(.caption.weight(.bold)).foregroundStyle(.teal) }
    func productThumbnailStyle() -> some View {
      frame(width: 76, height: 84)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 14))
    }
    func paginationActionStyle() -> some View { frame(maxWidth: .infinity).padding(.vertical, 8) }
  }
#endif
