import DummyCore
import Foundation

/// Asynchronous catalog actions isolated to the main actor.
@MainActor
public protocol ProductsInteracting: AnyObject {
  /// Searches only when the normalized query is not in progress, loaded, or in an error state.
  ///
  /// Preserves results when returning from a detail screen.
  /// Nonempty queries use the injected debounce strategy.
  ///
  /// - Parameter query: Text entered in the search field.
  func search(query: String) async
  /// Starts a new query generation and loads its first page.
  ///
  /// Clears previous results. Responses from earlier generations cannot
  /// modify the current state. Failures are published to the Store.
  ///
  /// - Parameters:
  ///   - query: Search text, normalized before loading.
  ///   - debounce: Whether to wait for the injected delay before querying the repository.
  func reset(query: String, debounce: Bool) async
  /// Loads the next page or retries the page that failed.
  ///
  /// Ignores concurrent calls, tasks that are already cancelled, and exhausted queries.
  /// Deduplicates IDs and advances the offset by the raw number of received items.
  /// Failures preserve the offset and are published to the Store; cancellation does not produce a visible error.
  func loadMore() async
  /// Requests prefetching when one of the last five products appears.
  ///
  /// Does not retry automatically while an error message is present.
  ///
  /// - Parameter appearingID: Identifier of the product whose row started the task.
  func loadMoreIfNeeded(appearingID: Int) async
}

/// Coordinates search and presentation using an injected pagination controller.
///
/// Keeps task handles to cancel previous searches and pages, even outside SwiftUI.
/// The generation protects query state; the controller protects page attempts.
@MainActor
public final class ProductsInteractor: ProductsInteracting {
  private let store: any ProductsStateStoring
  private let repository: any ProductRepository
  private let delay: any SearchDelaying
  private let paginationController: any PaginationControlling
  private var searchGeneration = UUID()
  private var activeSearchTask: Task<Void, Never>?
  private var activePageTask: Task<Void, Never>?
  private var activePageRequestID: UUID?

  /// Creates the Interactor with explicit dependencies.
  /// - Parameters:
  ///   - store: Destination for presentation state updates.
  ///   - repository: Source of product pages.
  ///   - delay: Debounce strategy that can be replaced in tests.
  ///   - paginationController: Sole owner of pagination rules.
  public init(
    store: any ProductsStateStoring, repository: any ProductRepository,
    delay: any SearchDelaying, paginationController: any PaginationControlling
  ) {
    self.store = store
    self.repository = repository
    self.delay = delay
    self.paginationController = paginationController
    publishCurrentPaginationState()
  }

  public func search(query: String) async {
    guard !Task.isCancelled else { return }
    let normalizedQuery = normalizeSearchQuery(query)
    guard shouldStartSearch(for: normalizedQuery) else { return }
    await reset(query: normalizedQuery, debounce: !normalizedQuery.isEmpty)
  }

  public func reset(query: String, debounce: Bool = false) async {
    guard !Task.isCancelled else { return }
    cancelTasksFromPreviousSearch()
    let generation = beginNewSearchGeneration(query: query)
    let task = Task { @MainActor [weak self] in
      guard let self else { return }
      await performSearchAfterWaitingIfNeeded(debounce, generation: generation)
    }
    activeSearchTask = task
    await waitForTaskAndPropagateCancellation(task)
    clearSearchTaskIfCurrent(generation: generation)
  }

  public func loadMore() async {
    guard canStartLoadingPage(),
      let request = paginationController.beginLoadingNextPageIfAvailable()
    else { return }
    let generation = searchGeneration
    let query = store.state.activeQuery
    publishLoadingPage(request, query: query)
    let task = Task { @MainActor [weak self] in
      guard let self else { return }
      await fetchAndPublishPageIfCurrent(request, query: query, generation: generation)
    }
    activePageRequestID = request.id
    activePageTask = task
    await waitForTaskAndPropagateCancellation(task)
  }

  public func loadMoreIfNeeded(appearingID: Int) async {
    guard shouldPrefetchProducts(appearingID: appearingID) else { return }
    await loadMore()
  }

  private func normalizeSearchQuery(_ query: String) -> String {
    query.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func shouldStartSearch(for query: String) -> Bool {
    guard store.state.activeQuery == query else { return true }
    if let activeSearchTask, !activeSearchTask.isCancelled { return false }
    if let activePageTask, !activePageTask.isCancelled { return false }
    // Repeated input is not a retry action; loadMore/reset remain explicit retries.
    return !store.state.hasLoaded && store.state.errorMessage == nil
  }

  private func cancelTasksFromPreviousSearch() {
    activeSearchTask?.cancel()
    activePageTask?.cancel()
    activeSearchTask = nil
    activePageTask = nil
    activePageRequestID = nil
  }

  private func waitForTaskAndPropagateCancellation(_ task: Task<Void, Never>) async {
    await withTaskCancellationHandler {
      await task.value
    } onCancel: {
      task.cancel()
    }
  }

  private func clearSearchTaskIfCurrent(generation: UUID) {
    guard isCurrentSearchGeneration(generation) else { return }
    activeSearchTask = nil
  }

  private func performSearchAfterWaitingIfNeeded(_ shouldWait: Bool, generation: UUID) async {
    guard await waitForSearchDelayIfNeeded(shouldWait, generation: generation) else { return }
    finishWaitingForSearchDelay(generation: generation)
    await loadMore()
  }

  private func fetchAndPublishPageIfCurrent(
    _ request: PaginationRequest, query: String, generation: UUID
  ) async {
    defer { finishPageAttempt(request, generation: generation) }
    do {
      try Task.checkCancellation()
      guard isCurrentSearchGeneration(generation) else { return }
      let page = try await fetchProductsPage(request, query: query)
      try Task.checkCancellation()
      guard isCurrentSearchGeneration(generation) else { return }
      acceptPageAndPublishProducts(page, request: request)
    } catch {
      publishLoadingFailureIfCurrent(error, generation: generation)
    }
  }

  private func beginNewSearchGeneration(query: String) -> UUID {
    searchGeneration = UUID()
    paginationController.resetPagination()
    var state = ProductsViewState(pageSize: paginationController.state.pageSize)
    state.pagination = paginationController.state
    state.activeQuery = normalizeSearchQuery(query)
    state.isWaitingForSearchDelay = true
    store.update { $0 = state }
    return searchGeneration
  }

  private func waitForSearchDelayIfNeeded(_ shouldWait: Bool, generation: UUID) async -> Bool {
    do {
      if shouldWait { try await delay.wait() }
      try Task.checkCancellation()
      return isCurrentSearchGeneration(generation)
    } catch {
      finishWaitingForSearchDelay(generation: generation)
      return false
    }
  }

  private func finishWaitingForSearchDelay(generation: UUID) {
    guard isCurrentSearchGeneration(generation) else { return }
    store.update { $0.isWaitingForSearchDelay = false }
  }

  private func isCurrentSearchGeneration(_ generation: UUID) -> Bool {
    searchGeneration == generation
  }

  private func canStartLoadingPage() -> Bool {
    !Task.isCancelled && !store.state.isWaitingForSearchDelay
  }

  private func publishLoadingPage(_ request: PaginationRequest, query: String) {
    store.update {
      $0.pagination = paginationController.state
      $0.errorMessage = nil
      $0.lastRequestURL =
        ProductsRequest(
          query: query, limit: request.pageSize, skip: request.offset
        ).url
    }
  }

  private func fetchProductsPage(_ request: PaginationRequest, query: String) async throws
    -> ProductPage
  {
    try await repository.products(query: query, limit: request.pageSize, skip: request.offset)
  }

  private func acceptPageAndPublishProducts(_ page: ProductPage, request: PaginationRequest) {
    guard
      paginationController.completeLoadingPage(
        request, receivedItemsCount: page.products.count,
        totalItems: page.total, responseOffset: page.skip)
    else { return }
    let newProducts = removeProductsAlreadyPresented(from: page.products)
    store.update {
      $0.products.append(contentsOf: newProducts.map(ProductViewData.init))
      $0.pagination = paginationController.state
    }
  }

  private func removeProductsAlreadyPresented(from products: [Product]) -> [Product] {
    var presentedIDs = Set(store.state.products.map(\.id))
    return products.filter { presentedIDs.insert($0.id).inserted }
  }

  private func publishLoadingFailureIfCurrent(_ error: any Error, generation: UUID) {
    guard isCurrentSearchGeneration(generation), !Task.isCancelled,
      !(error is CancellationError)
    else { return }
    store.update { $0.errorMessage = error.localizedDescription }
  }

  private func finishPageAttempt(_ request: PaginationRequest, generation: UUID) {
    paginationController.finishLoadingPageWithoutAdvancing(request)
    if activePageRequestID == request.id {
      activePageTask = nil
      activePageRequestID = nil
    }
    guard isCurrentSearchGeneration(generation) else { return }
    publishCurrentPaginationState()
  }

  private func publishCurrentPaginationState() {
    store.update { $0.pagination = paginationController.state }
  }

  private func shouldPrefetchProducts(appearingID: Int) -> Bool {
    guard store.state.errorMessage == nil,
      let index = store.state.products.firstIndex(where: { $0.id == appearingID })
    else { return false }
    return paginationController.shouldPrefetchNextPage(
      visibleItemIndex: index, loadedItemsCount: store.state.products.count)
  }
}
