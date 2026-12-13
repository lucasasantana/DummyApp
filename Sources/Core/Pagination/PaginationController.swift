/// Controls advancement, retries, concurrent loading exclusion, and the end of pagination.
///
/// Does not query repositories, store products, or present errors. A response
/// can only modify state while its attempt is still active.
@MainActor
public final class PaginationController: PaginationControlling {
  /// Current snapshot, modified only by controller operations.
  public private(set) var state: PaginationState
  private let prefetchItemCount: Int
  private var activeRequest: PaginationRequest?

  /// Configures page size and prefetch distance.
  /// - Parameters:
  ///   - pageSize: Number of items per request.
  ///   - prefetchItemCount: Number of trailing items that can trigger prefetching.
  /// - Precondition: Both values must be greater than zero.
  public init(pageSize: Int = 20, prefetchItemCount: Int = 5) {
    precondition(prefetchItemCount > 0)
    state = PaginationState(pageSize: pageSize)
    self.prefetchItemCount = prefetchItemCount
  }

  public func resetPagination() {
    activeRequest = nil
    state = PaginationState(pageSize: state.pageSize)
  }

  public func beginLoadingNextPageIfAvailable() -> PaginationRequest? {
    guard activeRequest == nil, state.canLoadMorePages else { return nil }
    let request = PaginationRequest(pageSize: state.pageSize, offset: state.nextOffset)
    activeRequest = request
    state.isLoadingPage = true
    return request
  }

  public func completeLoadingPage(
    _ request: PaginationRequest, receivedItemsCount: Int, totalItems: Int, responseOffset: Int
  ) -> Bool {
    guard isCurrentRequest(request) else { return false }
    updatePaginationAfterReceivingPage(
      receivedItemsCount: receivedItemsCount, totalItems: totalItems, responseOffset: responseOffset
    )
    releaseCurrentPageRequest()
    return true
  }

  public func finishLoadingPageWithoutAdvancing(_ request: PaginationRequest) {
    guard isCurrentRequest(request) else { return }
    releaseCurrentPageRequest()
  }

  public func shouldPrefetchNextPage(visibleItemIndex: Int, loadedItemsCount: Int) -> Bool {
    guard activeRequest == nil, state.canLoadMorePages,
      visibleItemIndex >= 0, visibleItemIndex < loadedItemsCount
    else { return false }
    return visibleItemIndex >= max(0, loadedItemsCount - prefetchItemCount)
  }

  private func releaseCurrentPageRequest() {
    activeRequest = nil
    state.isLoadingPage = false
  }

  private func isCurrentRequest(_ request: PaginationRequest) -> Bool {
    activeRequest?.id == request.id
  }

  private func updatePaginationAfterReceivingPage(
    receivedItemsCount: Int, totalItems: Int, responseOffset: Int
  ) {
    state.totalItems = totalItems
    state.nextOffset = responseOffset + receivedItemsCount
    state.hasLoadedPage = true
    state.hasReachedEnd = receivedItemsCount == 0 || state.nextOffset >= totalItems
  }
}
