import DummyCore
import DummyPresentation
import Foundation
import Observation
import Testing

private func productFixture(_ id: Int) throws -> Product {
  let data = Data(
    """
    {"id":\(id),"title":"Product \(id)","description":"Example","category":"test","price":10,"rating":4,"stock":1,"thumbnail":"https://example.com/\(id).png"}
    """.utf8)
  return try JSONDecoder().decode(Product.self, from: data)
}

private actor StubRepository: ProductRepository {
  var pages: [ProductPage]
  var offsets: [Int] = []
  var failNext = false
  init(_ pages: [ProductPage]) { self.pages = pages }
  func setFailure() { failNext = true }
  func product(id: Int) async throws -> Product { try productFixture(id) }
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    offsets.append(skip)
    if failNext {
      failNext = false
      throw APIError.httpStatus(503)
    }
    return pages.removeFirst()
  }
}

private actor ControlledRepository: ProductRepository {
  var pending: [String: CheckedContinuation<ProductPage, any Error>] = [:]
  func product(id: Int) async throws -> Product { try productFixture(id) }
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    try await withCheckedThrowingContinuation { pending[query] = $0 }
  }
  func contains(_ query: String) -> Bool { pending[query] != nil }
  func finish(_ query: String, with page: ProductPage) {
    pending.removeValue(forKey: query)?.resume(returning: page)
  }
}

@Test @MainActor func paginatesDeduplicatesAndStops() async throws {
  let repository = StubRepository([
    ProductPage(products: try [productFixture(1), productFixture(2)], total: 4, skip: 0, limit: 2),
    ProductPage(products: try [productFixture(2), productFixture(3)], total: 4, skip: 2, limit: 2),
  ])
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  await interactor.reset(query: "", debounce: false)
  await interactor.loadMore()
  await interactor.loadMore()
  #expect(store.state.products.map(\.id) == [1, 2, 3])
  #expect(store.state.nextOffset == 4)
  #expect(!store.state.canLoadMore)
  #expect(await repository.offsets == [0, 2])
}

@Test @MainActor func retriesSameOffsetAfterFailure() async throws {
  let repository = StubRepository([
    ProductPage(products: try [productFixture(1)], total: 1, skip: 0, limit: 2)
  ])
  await repository.setFailure()
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  await interactor.reset(query: "", debounce: false)
  #expect(store.state.errorMessage != nil)
  #expect(!store.state.isLoading)
  await interactor.loadMore()
  #expect(store.state.errorMessage == nil)
  #expect(store.state.products.count == 1)
  #expect(await repository.offsets == [0, 0])
}

@Test @MainActor func emptyPageStopsEvenWithInconsistentTotal() async {
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store,
    repository: StubRepository([ProductPage(products: [], total: 100, skip: 0, limit: 20)]),
    delay: SearchDelay(), paginationController: PaginationController(pageSize: store.state.pageSize)
  )
  await interactor.reset(query: "missing", debounce: false)
  #expect(store.state.hasLoaded)
  #expect(!store.state.canLoadMore)
}

@Test @MainActor func staleResponseCannotReplaceNewSearch() async throws {
  let repository = ControlledRepository()
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  let old = Task { await interactor.reset(query: "old", debounce: false) }
  while !(await repository.contains("old")) { await Task.yield() }
  let new = Task { await interactor.reset(query: "new", debounce: false) }
  while !(await repository.contains("new")) { await Task.yield() }
  await repository.finish(
    "new", with: ProductPage(products: try [productFixture(2)], total: 1, skip: 0, limit: 20))
  await new.value
  await repository.finish(
    "old", with: ProductPage(products: try [productFixture(1)], total: 1, skip: 0, limit: 20))
  await old.value
  #expect(store.state.products.map(\.id) == [2])
  #expect(store.state.activeQuery == "new")
  #expect(!store.state.isLoading)
}

@Test @MainActor func concurrentPaginationSendsOneRequest() async throws {
  let repository = ControlledRepository()
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  let initial = Task { await interactor.reset(query: "", debounce: false) }
  while !(await repository.contains("")) { await Task.yield() }
  await interactor.loadMore()
  await repository.finish(
    "", with: ProductPage(products: try [productFixture(1)], total: 1, skip: 0, limit: 20))
  await initial.value
  #expect(store.state.products.count == 1)
}

@Test @MainActor func cancelledDebounceDoesNotLeaveLoadingState() async {
  let repository = StubRepository([])
  let store = ProductsStore(pageSize: 2)
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  let task = Task { await interactor.reset(query: "phone", debounce: true) }
  await Task.yield()
  task.cancel()
  await task.value
  #expect(!store.state.isLoading)
  #expect(await repository.offsets.isEmpty)
}

@Test @MainActor func interactorMapsDomainProductsIntoPresentationState() async throws {
  let store = ProductsStore()
  let repository = StubRepository([
    ProductPage(products: try [productFixture(42)], total: 1, skip: 0, limit: 20)
  ])
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  await interactor.reset(query: " test ", debounce: false)
  let displayed = try #require(store.state.products.first)
  #expect(displayed.id == 42)
  #expect(displayed.categoryLabel == "TEST")
  #expect(displayed.stock == "1")
  #expect(store.state.activeQuery == "test")
}

@Test @MainActor func returningToCatalogPreservesPages() async throws {
  let store = ProductsStore()
  let repository = StubRepository([
    ProductPage(products: try [productFixture(1)], total: 100, skip: 0, limit: 20)
  ])
  let interactor = ProductsInteractor(
    store: store, repository: repository, delay: SearchDelay(),
    paginationController: PaginationController(pageSize: store.state.pageSize))
  await interactor.search(query: "")
  await interactor.search(query: "")
  #expect(await repository.offsets == [0])
  #expect(store.state.products.count == 1)
}

private actor ControlledDelay: SearchDelaying {
  var continuation: CheckedContinuation<Void, any Error>?
  var isWaiting: Bool { continuation != nil }
  func wait() async throws { try await withCheckedThrowingContinuation { continuation = $0 } }
  func release() {
    continuation?.resume()
    continuation = nil
  }
}

@MainActor @Observable
private final class ProductsStoreSpy: ProductsStateStoring {
  private(set) var state = ProductsViewState(pageSize: 20)
  var updates = 0
  func update(_ change: (inout ProductsViewState) -> Void) {
    change(&state)
    updates += 1
  }
}

@Test @MainActor func injectedDelayAndStoreControlSearchWithoutRealTime() async throws {
  let store = ProductsStoreSpy()
  let delay = ControlledDelay()
  let repository = StubRepository([
    ProductPage(products: try [productFixture(1)], total: 1, skip: 0, limit: 20)
  ])
  let interactor: any ProductsInteracting = ProductsInteractor(
    store: store, repository: repository, delay: delay,
    paginationController: PaginationController(pageSize: store.state.pageSize))
  let task = Task { await interactor.reset(query: "phone", debounce: true) }
  while !(await delay.isWaiting) { await Task.yield() }
  #expect(await repository.offsets.isEmpty)
  #expect(store.state.isLoading)
  await delay.release()
  await task.value
  #expect(await repository.offsets == [0])
  #expect(store.state.products.count == 1)
  #expect(!store.state.isLoading)
  #expect(store.updates > 0)
}

@MainActor
private final class UnavailablePaginationController: PaginationControlling {
  let state = PaginationState(pageSize: 20)
  private(set) var attemptedRequestsCount = 0
  func resetPagination() {}
  func beginLoadingNextPageIfAvailable() -> PaginationRequest? {
    attemptedRequestsCount += 1
    return nil
  }
  func completeLoadingPage(
    _ request: PaginationRequest, receivedItemsCount: Int, totalItems: Int, responseOffset: Int
  ) -> Bool { false }
  func finishLoadingPageWithoutAdvancing(_ request: PaginationRequest) {}
  func shouldPrefetchNextPage(visibleItemIndex: Int, loadedItemsCount: Int) -> Bool { false }
}

@Test @MainActor func injectedControllerCanPreventRepositoryRequests() async {
  let controller = UnavailablePaginationController()
  let repository = StubRepository([])
  let interactor = ProductsInteractor(
    store: ProductsStore(), repository: repository,
    delay: SearchDelay(), paginationController: controller)
  await interactor.loadMore()
  #expect(controller.attemptedRequestsCount == 1)
  #expect(await repository.offsets.isEmpty)
}
