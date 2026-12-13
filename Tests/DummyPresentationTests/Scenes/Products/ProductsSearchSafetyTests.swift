import DummyCore
import DummyPresentation
import Foundation
import Testing

private func searchPage(productID: Int = 1, total: Int = 1, offset: Int = 0) throws -> ProductPage {
  let product = try JSONDecoder().decode(
    Product.self,
    from: Data(
      """
      {"id":\(productID),"title":"Product \(productID)","description":"Example","category":"test","price":10,"rating":4,"stock":1,"thumbnail":"file:///fixture.png"}
      """.utf8))
  return ProductPage(products: [product], total: total, skip: offset, limit: 1)
}

/// Deliberately ignores cancellation until released, exercising late completion guards.
private actor SearchDelayGate: SearchDelaying {
  private(set) var calls = 0
  private var pending: [Int: CheckedContinuation<Void, Never>] = [:]
  func wait() async throws {
    let index = calls
    calls += 1
    await withCheckedContinuation { pending[index] = $0 }
  }
  func release(_ index: Int) { pending.removeValue(forKey: index)?.resume() }
}

private struct ImmediateSearchDelay: SearchDelaying {
  func wait() async throws { try Task.checkCancellation() }
}

/// Records cancellation in the repository task, even if its response arrives later.
private actor SearchRepositoryGate: ProductRepository {
  struct Request: Sendable {
    let query: String
    let offset: Int
  }
  private(set) var requests: [Request] = []
  private(set) var cancelledRequests: Set<Int> = []
  private var pending: [Int: CheckedContinuation<ProductPage, any Error>] = [:]

  func product(id: Int) async throws -> Product { throw APIError.httpStatus(404) }
  func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
    let index = requests.count
    requests.append(Request(query: query, offset: skip))
    defer { if Task.isCancelled { cancelledRequests.insert(index) } }
    return try await withCheckedThrowingContinuation { pending[index] = $0 }
  }
  func succeed(_ index: Int, with page: ProductPage) {
    pending.removeValue(forKey: index)?.resume(returning: page)
  }
  func fail(_ index: Int, status: Int) {
    pending.removeValue(forKey: index)?.resume(throwing: APIError.httpStatus(status))
  }
}

@MainActor
private func waitForSearchCondition(_ condition: () async -> Bool) async -> Bool {
  for _ in 0..<10_000 {
    if await condition() { return true }
    await Task.yield()
  }
  return false
}

@MainActor
private func makeSearchInteractor(
  store: ProductsStore, repository: SearchRepositoryGate,
  delay: any SearchDelaying = ImmediateSearchDelay()
) -> ProductsInteractor {
  ProductsInteractor(
    store: store, repository: repository, delay: delay,
    paginationController: PaginationController(pageSize: 1))
}

@Test @MainActor func equivalentQueryDuringDebounceOrAfterSuccessDoesNotRequestAgain() async throws
{
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let delay = SearchDelayGate()
  let interactor = makeSearchInteractor(store: store, repository: repository, delay: delay)
  let search = Task { await interactor.search(query: " phone \n") }
  try #require(await waitForSearchCondition { await delay.calls == 1 })
  await interactor.search(query: "phone")
  #expect(await delay.calls == 1)
  #expect(await repository.requests.isEmpty)
  await delay.release(0)
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  await repository.succeed(0, with: try searchPage())
  await search.value
  await interactor.search(query: " phone ")
  #expect(await repository.requests.count == 1)
  #expect(store.state.activeQuery == "phone")
}

@Test @MainActor func rapidTypingOnlyRequestsTheLastQueryEvenWithoutCallerCancellation()
  async throws
{
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let delay = SearchDelayGate()
  let interactor = makeSearchInteractor(store: store, repository: repository, delay: delay)
  let first = Task { await interactor.search(query: "p") }
  try #require(await waitForSearchCondition { await delay.calls == 1 })
  let second = Task { await interactor.search(query: "ph") }
  try #require(await waitForSearchCondition { await delay.calls == 2 })
  let last = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await delay.calls == 3 })
  await delay.release(0)
  await delay.release(1)
  await first.value
  await second.value
  #expect(await repository.requests.isEmpty)
  #expect(store.state.isLoading)
  await delay.release(2)
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  #expect(await repository.requests.first?.query == "phone")
  await repository.succeed(0, with: try searchPage())
  await last.value
  #expect(!store.state.isLoading)
}

@Test @MainActor func replacingSearchCancelsNetworkTaskAndIgnoresItsLateResponse() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let old = Task { await interactor.reset(query: "phone", debounce: false) }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  let current = Task { await interactor.reset(query: "laptop", debounce: false) }
  try #require(await waitForSearchCondition { await repository.requests.count == 2 })
  await repository.succeed(0, with: try searchPage(productID: 1))
  await old.value
  #expect(await repository.cancelledRequests.contains(0))
  #expect(store.state.products.isEmpty)
  #expect(store.state.isLoading)
  #expect(store.state.activeQuery == "laptop")
  await repository.succeed(1, with: try searchPage(productID: 2))
  await current.value
  #expect(store.state.products.map(\.id) == [2])
}

@Test @MainActor func equivalentQueryWhileNetworkIsPendingDoesNotRestartRequest() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let search = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  await interactor.search(query: " phone\n")
  #expect(await repository.requests.count == 1)
  await repository.succeed(0, with: try searchPage())
  await search.value
  #expect(await repository.cancelledRequests.isEmpty)
  #expect(store.state.products.count == 1)
}

@Test @MainActor func newQueryCancelsManualPaginationAndRestartsOffset() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let initial = Task { await interactor.reset(query: "", debounce: false) }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  await repository.succeed(0, with: try searchPage(total: 3))
  await initial.value
  let nextPage = Task { await interactor.loadMore() }
  try #require(await waitForSearchCondition { await repository.requests.count == 2 })
  let search = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await repository.requests.count == 3 })
  await repository.succeed(1, with: try searchPage(productID: 2, total: 3, offset: 1))
  await nextPage.value
  #expect(await repository.cancelledRequests.contains(1))
  #expect(store.state.products.isEmpty)
  #expect(store.state.isLoading)
  #expect(await repository.requests.map(\.offset) == [0, 1, 0])
  await repository.succeed(2, with: try searchPage(productID: 3))
  await search.value
  #expect(store.state.products.map(\.id) == [3])
}

@Test @MainActor func callerCancellationReachesRepositoryAndAllowsRetryAtSameOffset() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let search = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  search.cancel()
  await repository.succeed(0, with: try searchPage())
  await search.value
  #expect(await repository.cancelledRequests.contains(0))
  #expect(store.state.products.isEmpty)
  #expect(store.state.errorMessage == nil)
  #expect(!store.state.isLoading)
  let retry = Task { await interactor.loadMore() }
  try #require(await waitForSearchCondition { await repository.requests.count == 2 })
  #expect(await repository.requests.map(\.offset) == [0, 0])
  await repository.succeed(1, with: try searchPage())
  await retry.value
  #expect(store.state.hasLoaded)
}

@Test @MainActor func repeatedFailedQueryRequiresExplicitRetry() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let search = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  await repository.fail(0, status: 503)
  await search.value
  #expect(store.state.errorMessage != nil)
  await interactor.search(query: " phone ")
  #expect(await repository.requests.count == 1)
  let retry = Task { await interactor.loadMore() }
  try #require(await waitForSearchCondition { await repository.requests.count == 2 })
  await repository.succeed(1, with: try searchPage())
  await retry.value
  #expect(store.state.errorMessage == nil)
  #expect(store.state.products.count == 1)
}

@Test @MainActor func alreadyCancelledCallerCannotResetCatalogOrStartRequest() async {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let search = Task { await interactor.search(query: "phone") }
  search.cancel()
  await search.value
  #expect(await repository.requests.isEmpty)
  #expect(store.state.activeQuery.isEmpty)
  #expect(!store.state.isLoading)
}

@Test @MainActor func clearingPendingSearchImmediatelyLoadsUnfilteredCatalog() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let delay = SearchDelayGate()
  let interactor = makeSearchInteractor(store: store, repository: repository, delay: delay)
  let search = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await delay.calls == 1 })
  let clear = Task { await interactor.search(query: " \n ") }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  #expect(await repository.requests.first?.query == "")
  #expect(await delay.calls == 1)
  await delay.release(0)
  await search.value
  await repository.succeed(0, with: try searchPage())
  await clear.value
  #expect(store.state.activeQuery.isEmpty)
  #expect(store.state.products.count == 1)
}

@Test @MainActor func lateFailureFromCancelledSearchCannotOverwriteCurrentFailure() async throws {
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let interactor = makeSearchInteractor(store: store, repository: repository)
  let old = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  let current = Task { await interactor.search(query: "laptop") }
  try #require(await waitForSearchCondition { await repository.requests.count == 2 })
  await repository.fail(1, status: 503)
  await current.value
  let currentFailure = store.state.errorMessage
  await repository.fail(0, status: 404)
  await old.value
  #expect(await repository.cancelledRequests.contains(0))
  #expect(store.state.errorMessage == currentFailure)
  #expect(store.state.errorMessage?.contains("503") == true)
  #expect(store.state.activeQuery == "laptop")
  #expect(!store.state.isLoading)
}

@Test @MainActor func cancelledDebounceAllowsSameQueryToRestartWithoutAcceptingOldCompletion()
  async throws
{
  let store = ProductsStore()
  let repository = SearchRepositoryGate()
  let delay = SearchDelayGate()
  let interactor = makeSearchInteractor(store: store, repository: repository, delay: delay)
  let old = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await delay.calls == 1 })
  old.cancel()
  let current = Task { await interactor.search(query: "phone") }
  try #require(await waitForSearchCondition { await delay.calls == 2 })
  await delay.release(0)
  await old.value
  #expect(store.state.isLoading)
  #expect(await repository.requests.isEmpty)
  await delay.release(1)
  try #require(await waitForSearchCondition { await repository.requests.count == 1 })
  await repository.succeed(0, with: try searchPage())
  await current.value
  #expect(store.state.products.count == 1)
  #expect(!store.state.isLoading)
}
