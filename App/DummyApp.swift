import DummyCore
import DummyPresentation
import Foundation
import SwiftUI

@main
struct DummyApp: App {
  private let factory: any ProductsFeatureBuilding

  init() {
    #if DEBUG
      if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
        factory = ProductsFeatureFactory(
          repository: UITestProductRepository(
            failFirstDetail: ProcessInfo.processInfo.arguments.contains("--detail-fails-once")),
          delay: SearchDelay())
        return
      }
    #endif
    let client = URLSessionHTTPClient(session: .shared)
    let repository = DummyJSONRepository(client: client)
    factory = ProductsFeatureFactory(repository: repository, delay: SearchDelay())
  }

  var body: some Scene {
    WindowGroup { ProductsScene(factory: factory) }
  }
}
