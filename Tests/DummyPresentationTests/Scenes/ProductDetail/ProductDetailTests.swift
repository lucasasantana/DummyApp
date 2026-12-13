import DummyCore
import DummyPresentation
import Foundation
import Observation
import Testing

private func fixture(_ id: Int) throws -> Product {
  try JSONDecoder().decode(
    Product.self,
    from: Data(
      """
      {"id":\(id),"title":"Remote","description":"Example","category":"test","price":10,"rating":4,"stock":1,"thumbnail":"https://example.com/image.png"}
      """.utf8))
}

private actor DetailRepository: ProductRepository {
  var ids: [Int] = []
  var shouldFail = true
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    ProductPage(products: [], total: 0, skip: skip, limit: limit)
  }
  func product(id: Int) async throws -> Product {
    ids.append(id)
    if shouldFail {
      shouldFail = false
      throw APIError.httpStatus(503)
    }
    return try fixture(id)
  }
}

@MainActor @Observable
private final class DetailStoreSpy: ProductDetailStateStoring {
  private(set) var state: ProductDetailState = .idle
  var transitions: [ProductDetailState] = []
  func setState(_ state: ProductDetailState) {
    self.state = state
    transitions.append(state)
  }
}

@Test @MainActor func detailRetriesThenKeepsLoadedProduct() async throws {
  let store = DetailStoreSpy()
  let repository = DetailRepository()
  let interactor = ProductDetailInteractor(productID: 42, store: store, repository: repository)
  await interactor.load()
  guard case .failed = store.state else {
    Issue.record("Expected failed state")
    return
  }
  await interactor.load()
  guard case .loaded(let product) = store.state else {
    Issue.record("Expected loaded state")
    return
  }
  #expect(product.id == 42)
  #expect(product.title == "Remote")
  await interactor.load()
  #expect(await repository.ids == [42, 42])
  #expect(store.transitions.count == 4)
}

private actor SuspendedDetailRepository: ProductRepository {
  var pending: CheckedContinuation<Product, any Error>?
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    ProductPage(products: [], total: 0, skip: skip, limit: limit)
  }
  func product(id: Int) async throws -> Product {
    try await withCheckedThrowingContinuation { pending = $0 }
  }
  var hasPending: Bool { pending != nil }
  func finish() throws {
    pending?.resume(returning: try fixture(1))
    pending = nil
  }
}

@Test @MainActor func cancelledDetailDoesNotPublishLateResponse() async throws {
  let store = ProductDetailStore()
  let repository = SuspendedDetailRepository()
  let interactor = ProductDetailInteractor(productID: 1, store: store, repository: repository)
  let task = Task { await interactor.load() }
  while !(await repository.hasPending) { await Task.yield() }
  task.cancel()
  try await repository.finish()
  await task.value
  guard case .idle = store.state else {
    Issue.record("Cancellation must restore idle")
    return
  }
}

@Test @MainActor func factoryCreatesIndependentDetailStores() async {
  let factory: any ProductsFeatureBuilding = ProductsFeatureFactory(
    repository: DetailRepository(), delay: SearchDelay())
  let first = factory.makeDetail(productID: 1)
  let second = factory.makeDetail(productID: 2)
  #expect(first.store !== second.store)
  await first.interactor.load()
  guard case .idle = second.store.state else {
    Issue.record("Detail states must be isolated")
    return
  }
}
