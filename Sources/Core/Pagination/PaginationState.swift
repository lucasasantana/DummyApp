/// Snapshot of pagination rules, independent of products, networking, and the interface.
public struct PaginationState: Equatable, Sendable {
  /// Maximum number of items requested in each page.
  public let pageSize: Int
  /// Total number of results reported by the last accepted response.
  public internal(set) var totalItems = 0
  /// Offset of the next page, calculated from the raw number of received items.
  public internal(set) var nextOffset = 0
  /// Indicates a page request in progress.
  public internal(set) var isLoadingPage = false
  /// Indicates whether a page has been received since the last reset.
  public internal(set) var hasLoadedPage = false
  internal var hasReachedEnd = false

  /// Creates empty pagination state that allows requesting the first page.
  /// - Parameter pageSize: Positive page size.
  /// - Precondition: `pageSize > 0`.
  public init(pageSize: Int) {
    precondition(pageSize > 0)
    self.pageSize = pageSize
  }

  /// Indicates whether pages are available, regardless of an active load.
  public var canLoadMorePages: Bool {
    !hasReachedEnd && (!hasLoadedPage || nextOffset < totalItems)
  }
}
