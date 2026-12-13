#if os(iOS)
  import SwiftUI

  extension Text {
    func sectionTitleStyle() -> some View { font(.title2.bold()) }
    func productTitleStyle() -> some View { font(.subheadline.weight(.semibold)).lineLimit(2) }
    func productPriceStyle() -> some View { font(.subheadline.bold()) }
    func detailPriceStyle() -> some View { font(.title3.bold()).foregroundStyle(.teal) }
    func categoryLabelStyle() -> some View {
      font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
    }
    func supportingTextStyle() -> some View { font(.subheadline).foregroundStyle(.secondary) }
    func diagnosticTextStyle() -> some View { font(.callout.monospaced()).textSelection(.enabled) }
  }
#endif
