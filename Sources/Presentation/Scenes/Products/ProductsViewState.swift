import DummyCore
import Foundation

/// How loading the next catalog page is triggered.
public enum LoadingMode: String, CaseIterable, Identifiable, Sendable {
  /// Prefetches when items near the end of the list appear.
  case infinite = "Infinite scroll"
  /// Loading requested through the list button.
  case manual = "Carregar mais"
  /// Stable identity of the loading mode.
  public var id: Self { self }
}

/// Catalog presentation snapshot maintained by ``ProductsStore``.
///
/// ``ProductsInteractor`` controls transitions through ``ProductsStateStoring``.
public struct ProductsViewState: Sendable {
  /// Deduplicated products formatted for presentation.
  public internal(set) var products: [ProductViewData] = []
  /// Snapshot published by the controller; the Store does not recalculate pagination rules.
  public internal(set) var pagination: PaginationState
  /// Indicates the search delay before a page request starts.
  internal var isWaitingForSearchDelay = false
  /// Total number of results reported by the server.
  public var total: Int { pagination.totalItems }
  /// Offset of the next page.
  public var nextOffset: Int { pagination.nextOffset }
  /// Indicates an active debounce wait or page request.
  public var isLoading: Bool { isWaitingForSearchDelay || pagination.isLoadingPage }
  /// Indicates that the first page of the query has been received.
  public var hasLoaded: Bool { pagination.hasLoadedPage }
  /// Message from the last failure for the current query, if any.
  public internal(set) var errorMessage: String?
  /// Normalized query associated with the loaded products.
  public internal(set) var activeQuery = ""
  /// URL of the last request started for this query.
  public internal(set) var lastRequestURL: URL?
  /// Number of items requested in each page.
  public var pageSize: Int { pagination.pageSize }

  /// Creates the initial catalog state.
  ///
  /// - Parameter pageSize: Positive page size.
  /// - Precondition: `pageSize > 0`.
  public init(pageSize: Int) {
    pagination = PaginationState(pageSize: pageSize)
  }

  /// Indicates whether the query still allows loading a page.
  ///
  /// Allows the initial load before the first response. An empty page
  /// or reaching the total ends pagination.
  public var canLoadMore: Bool { pagination.canLoadMorePages }
}
