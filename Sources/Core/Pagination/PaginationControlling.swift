/// Replaceable pagination contract isolated to the main actor.
@MainActor
public protocol PaginationControlling: AnyObject {
  /// Current snapshot of pagination rules.
  var state: PaginationState { get }

  /// Clears metadata and invalidates any previous attempt.
  func resetPagination()

  /// Reserves the next page when results are available and no load is active.
  /// - Returns: Reserved attempt, or `nil` when loading should be skipped.
  func beginLoadingNextPageIfAvailable() -> PaginationRequest?

  /// Accepts a response only when it matches the active attempt.
  /// - Parameters:
  ///   - request: Attempt that produced the response.
  ///   - receivedItemsCount: Raw number of received items, before deduplication.
  ///   - totalItems: Total number of results reported by the server.
  ///   - responseOffset: Offset reported in the response.
  /// - Returns: `true` if the response updated pagination state.
  func completeLoadingPage(
    _ request: PaginationRequest, receivedItemsCount: Int, totalItems: Int, responseOffset: Int
  ) -> Bool

  /// Releases an attempt after failure or cancellation, preserving the offset for retry.
  /// - Parameter request: Attempt that finished without an accepted page.
  func finishLoadingPageWithoutAdvancing(_ request: PaginationRequest)

  /// Checks whether a visible item has entered the configured prefetch region.
  /// - Parameters:
  ///   - visibleItemIndex: Index of the item in the deduplicated list.
  ///   - loadedItemsCount: Number of displayed items.
  /// - Returns: Whether the next page can be prefetched.
  func shouldPrefetchNextPage(visibleItemIndex: Int, loadedItemsCount: Int) -> Bool
}
